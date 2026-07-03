import Foundation
@testable import VehicleDataCapture

enum TestError: Error { case boom }

extension SubmissionPayload {
    /// An empty payload with explicit element types (avoids ambiguity with the memberwise init).
    static var emptyTest: SubmissionPayload {
        SubmissionPayload(fields: [VehicleField](), evidence: [EvidenceStep]())
    }
}

/// Spy for the domain repository boundary. Records submitted payloads and returns stubbed values.
final class SpyVehicleRepository: VehicleRepository, @unchecked Sendable {
    var stubbedFields: [VehicleField] = []
    var stubbedUploadReference = "ref"
    var stubbedResult = SubmissionResult(confirmationID: "C1")
    var submitError: Error?

    private(set) var submittedPayloads: [SubmissionPayload] = []

    func loadVehicle() async throws -> [VehicleField] { stubbedFields }

    func uploadEvidenceImage(_ imageData: Data, for kind: EvidenceKind) async throws -> String {
        stubbedUploadReference
    }

    func submit(_ payload: SubmissionPayload) async throws -> SubmissionResult {
        submittedPayloads.append(payload)
        if let submitError { throw submitError }
        return stubbedResult
    }
}

/// Stub recognizer that returns a preset VIN.
struct StubVINTextRecognizer: VINTextRecognizer {
    var vin: String?
    func recognizeVIN(in imageData: Data) async -> String? { vin }
}

/// Spy for the data-layer remote source. Records uploaded kinds and returns stubbed wire models.
final class SpyRemoteVehicleDataSource: RemoteVehicleDataSource, @unchecked Sendable {
    var stubbedVehicle = VehicleResponseDataModel(fields: [])
    var stubbedUploadKey = "s3://key"
    var stubbedResponse = SubmissionResponseDataModel(confirmationId: "CONF-1")
    var error: Error?

    private(set) var uploadedKinds: [String] = []

    func fetchVehicle() async throws -> VehicleResponseDataModel {
        if let error { throw error }
        return stubbedVehicle
    }

    func uploadEvidenceImage(_ imageData: Data, kind: String) async throws -> String {
        uploadedKinds.append(kind)
        if let error { throw error }
        return stubbedUploadKey
    }

    func submit(_ payload: SubmissionPayload) async throws -> SubmissionResponseDataModel {
        if let error { throw error }
        return stubbedResponse
    }
}
