import Foundation

/// Transport-level contract. The repository talks to this; the concrete type can be a real
/// network client or the mock. Trades in wire models, never domain models.
protocol RemoteVehicleDataSource: Sendable {
    func fetchVehicle() async throws -> VehicleResponseDataModel

    /// Upload an evidence image as `multipart/form-data` (image part + metadata) and return the
    /// stored object key. That key is the reference the submission payload carries.
    func uploadEvidenceImage(_ imageData: Data, kind: String) async throws -> String

    func submit(_ payload: SubmissionPayload) async throws -> SubmissionResponseDataModel
}
