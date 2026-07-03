import Foundation

/// Concrete repository: maps wire models to/from domain models and delegates transport to the data source.
/// All mapping (and the risk of unknown backend values) is contained here.
struct VehicleRepositoryImpl: VehicleRepository {
    let remote: RemoteVehicleDataSource

    func loadVehicle() async throws -> [VehicleField] {
        let model = try await remote.fetchVehicle()
        return model.fields.compactMap(Self.mapField)
    }

    func uploadEvidenceImage(_ imageData: Data, for kind: EvidenceKind) async throws -> String {
        try await remote.uploadEvidenceImage(imageData, kind: kind.rawValue)
    }

    func submit(_ payload: SubmissionPayload) async throws -> SubmissionResult {
        let response = try await remote.submit(payload)
        return SubmissionResult(confirmationID: response.confirmationId)
    }

    // MARK: - Mapping

    private static func mapField(_ model: VehicleResponseDataModel.FieldModel) -> VehicleField? {
        guard let key = VehicleFieldKey(rawValue: model.key) else { return nil }
        // Unknown status from the backend is treated as needing review rather than trusted.
        let status = FieldStatus(rawValue: model.status) ?? .needsReview
        return VehicleField(key: key, value: model.value, status: status)
    }
}
