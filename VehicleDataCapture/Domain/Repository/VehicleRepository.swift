import Foundation

/// Domain-owned boundary to the outside world. The presentation layer depends only on this;
/// the data layer provides the implementation (Dependency Inversion).
protocol VehicleRepository: Sendable {
    /// Load the backend-provided vehicle fields for review.
    func loadVehicle() async throws -> [VehicleField]

    /// Upload an evidence image and return the reference (object key) to store in the payload.
    func uploadEvidenceImage(_ imageData: Data, for kind: EvidenceKind) async throws -> String

    /// Submit the derived payload and return the backend acknowledgement.
    func submit(_ payload: SubmissionPayload) async throws -> SubmissionResult
}
