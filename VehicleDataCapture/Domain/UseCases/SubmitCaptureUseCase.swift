import Foundation

enum SubmitCaptureError: Error {
    /// The capture failed validation (unresolved fields or incomplete evidence).
    case incomplete
    /// The repository failed to submit (network, server, etc.).
    case submissionFailed(underlying: Error)
}

/// The one necessary use case: validate the capture, derive the payload, and submit it.
/// `canSubmit` is the single submit rule, reused by the view model to drive the submit button.
struct SubmitCaptureUseCase {
    let repository: VehicleRepository

    func canSubmit(fields: [VehicleField], evidence: [EvidenceStep]) -> Bool {
        fields.allSatisfy(\.isConfirmed) && evidence.allSatisfy(\.isComplete)
    }

    func callAsFunction(fields: [VehicleField], evidence: [EvidenceStep]) async throws -> SubmissionResult {
        guard canSubmit(fields: fields, evidence: evidence) else {
            throw SubmitCaptureError.incomplete
        }

        let payload = SubmissionPayload(fields: fields, evidence: evidence)
        do {
            return try await repository.submit(payload)
        } catch {
            throw SubmitCaptureError.submissionFailed(underlying: error)
        }
    }
}
