import Foundation

/// Mock data source: simulates latency and configurable, per-operation failures so the loading
/// and error paths are exercisable without a real backend.
///
/// Examples:
///   MockRemoteVehicleDataSource()                              // everything succeeds
///   MockRemoteVehicleDataSource(failures: [.load: .network])  // loading fails
///   MockRemoteVehicleDataSource(failures: [.upload: .timeout]) // image upload fails
///   MockRemoteVehicleDataSource(failures: [.submit: .server])  // submission fails
struct MockRemoteVehicleDataSource: RemoteVehicleDataSource {

    /// The operations that can be made to fail.
    enum Operation: Hashable { case load, upload, submit }

    /// Simulated problem kinds, each with a user-facing message.
    enum MockError: Error, LocalizedError {
        case network
        case timeout
        case server
        case unauthorized

        var errorDescription: String? {
            switch self {
            case .network: return "No network connection."
            case .timeout: return "The request timed out."
            case .server: return "The server returned an error."
            case .unauthorized: return "You are not authorized to do this."
            }
        }
    }

    /// Artificial delay applied to every call.
    var latency: Duration = .milliseconds(600)
    /// Which operations should fail, and with which error. Empty = everything succeeds.
    var failures: [Operation: MockError] = [:]

    func fetchVehicle() async throws -> VehicleResponseDataModel {
        try await run(.load)
        return VehicleResponseDataModel(fields: [
            .init(key: "vin", value: "1HGCM82633A004352", status: "confirmed"),
            .init(key: "year", value: "2019", status: "confirmed"),
            .init(key: "make", value: "Honda", status: "needsReview"),
            .init(key: "model", value: nil, status: "missing")
        ])
    }

    func uploadEvidenceImage(_ imageData: Data, kind: String) async throws -> String {
        try await run(.upload)
        return "s3://evidence/\(kind)/\(UUID().uuidString).jpg"
    }

    func submit(_ payload: SubmissionPayload) async throws -> SubmissionResponseDataModel {
        try await run(.submit)
        return SubmissionResponseDataModel(confirmationId: "MOCK-\(UUID().uuidString.prefix(8))")
    }

    /// Wait the artificial latency, then throw if this operation is configured to fail.
    private func run(_ operation: Operation) async throws {
        try await Task.sleep(for: latency)
        if let error = failures[operation] { throw error }
    }
}
