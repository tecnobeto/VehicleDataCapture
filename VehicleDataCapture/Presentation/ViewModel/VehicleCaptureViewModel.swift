import Foundation
import Observation

/// Owns the whole capture flow state (single source of truth) and orchestration.
/// UI-free on purpose: no SwiftUI import, so it is unit testable with a mock repository.
@MainActor
@Observable
final class VehicleCaptureViewModel {

    enum LoadState: Equatable {
        case loading
        case loaded
        case failed(String)
    }

    enum SubmitState: Equatable {
        case idle
        case submitting
        case succeeded(confirmationID: String)
        case failed(String)
    }

    private(set) var loadState: LoadState = .loading
    private(set) var submitState: SubmitState = .idle

    var fields: [VehicleField] = []
    var evidence: [EvidenceStep] = EvidenceStep.requiredSteps

    /// VIN read from the VIN-plate photo by OCR, offered to the user as a suggestion.
    private(set) var detectedVIN: String?

    /// Selected image bytes held until submit, keyed by step. Never leaves the view model.
    private var pendingImageData: [EvidenceKind: Data] = [:]

    private let repository: VehicleRepository
    private let submitCapture: SubmitCaptureUseCase
    private let validator: VehicleFieldValidator
    private let recognizer: VINTextRecognizer

    init(repository: VehicleRepository,
         validator: VehicleFieldValidator? = nil,
         recognizer: VINTextRecognizer = VisionVINTextRecognizer()) {
        self.repository = repository
        self.submitCapture = SubmitCaptureUseCase(repository: repository)
        self.validator = validator ?? VehicleFieldValidator()
        self.recognizer = recognizer
    }

    /// Derived submit gate. Reads the single rule that lives in the use case.
    var canSubmit: Bool {
        submitCapture.canSubmit(fields: fields, evidence: evidence)
    }

    // MARK: - Load

    func load() async {
        loadState = .loading
        do {
            fields = try await repository.loadVehicle()
            evidence = EvidenceStep.requiredSteps
            loadState = .loaded
        } catch {
            loadState = .failed(message(for: error, fallback: "Couldn't load vehicle data."))
        }
    }

    // MARK: - Edit

    /// Edit a field's value only. Status never changes on a keystroke; reviewing is an explicit action.
    func updateFieldValue(_ key: VehicleFieldKey, value: String) {
        mutateField(key) { $0.value = value }
    }

    /// Whether the field can be confirmed: it is not already confirmed and its value passes validation.
    /// Drives the per-field Confirm button.
    func canConfirm(_ key: VehicleFieldKey) -> Bool {
        guard let field = field(key), !field.isConfirmed else { return false }
        return validator.status(for: key, value: field.value) == .confirmed
    }

    /// Explicit user confirmation: mark the field reviewed. No-op if the value is not valid.
    func confirmField(_ key: VehicleFieldKey) {
        guard canConfirm(key) else { return }
        mutateField(key) { $0.status = .confirmed }
    }

    /// Select an image for a step. Bytes are held locally; upload is deferred to submit.
    func selectEvidenceImage(_ imageData: Data, for kind: EvidenceKind) {
        pendingImageData[kind] = imageData
        mutateStep(kind) {
            $0.isImageSelected = true
            $0.imageReference = nil
        }
    }

    /// Run OCR on the VIN-plate photo and surface any detected VIN as a suggestion.
    func detectVIN(in imageData: Data) async {
        detectedVIN = await recognizer.recognizeVIN(in: imageData)
    }

    /// Apply the detected VIN to the review field. It returns to needs-review so the user confirms
    /// the OCR value (evidence supersedes the prior value).
    func applyDetectedVIN() {
        guard let detectedVIN else { return }
        mutateField(.vin) {
            $0.value = detectedVIN
            $0.status = .needsReview
        }
    }

    // MARK: - Lookup helpers

    private func field(_ key: VehicleFieldKey) -> VehicleField? {
        fields.first { $0.key == key }
    }

    private func mutateField(_ key: VehicleFieldKey, _ change: (inout VehicleField) -> Void) {
        guard let index = fields.firstIndex(where: { $0.key == key }) else { return }
        change(&fields[index])
    }

    private func mutateStep(_ kind: EvidenceKind, _ change: (inout EvidenceStep) -> Void) {
        guard let index = evidence.firstIndex(where: { $0.kind == kind }) else { return }
        change(&evidence[index])
    }

    /// Reinitialize the flow after a successful submission, then reload fresh data.
    func reset() async {
        submitState = .idle
        pendingImageData = [:]
        detectedVIN = nil
        evidence = EvidenceStep.requiredSteps
        await load()
    }

    // MARK: - Submit

    func submit() async {
        submitState = .submitting
        do {
            try await uploadPendingImages()
            let result = try await submitCapture(fields: fields, evidence: evidence)
            submitState = .succeeded(confirmationID: result.confirmationID)
        } catch {
            submitState = .failed(message(for: error, fallback: "Submission failed. Please try again."))
        }
    }

    /// A user-facing message for an error, preferring a described (LocalizedError) cause.
    private func message(for error: Error, fallback: String) -> String {
        if case SubmitCaptureError.submissionFailed(let underlying) = error {
            return (underlying as? LocalizedError)?.errorDescription ?? fallback
        }
        return (error as? LocalizedError)?.errorDescription ?? fallback
    }

    /// Upload the selected images in parallel, then store each returned key.
    /// If any upload fails, the whole submit fails and nothing is sent.
    private func uploadPendingImages() async throws {
        async let vinPlate = uploadImage(for: .vinPlate)
        async let odometer = uploadImage(for: .odometer)
        async let exteriorPhoto = uploadImage(for: .exteriorPhoto)

        for case let (kind, key)? in try await [vinPlate, odometer, exteriorPhoto] {
            mutateStep(kind) { $0.imageReference = key }
        }
    }

    /// Upload the pending image for a step, if one is selected. Returns nil when there's nothing to upload.
    private func uploadImage(for kind: EvidenceKind) async throws -> (EvidenceKind, String)? {
        guard let data = pendingImageData[kind] else { return nil }
        return (kind, try await repository.uploadEvidenceImage(data, for: kind))
    }
}
