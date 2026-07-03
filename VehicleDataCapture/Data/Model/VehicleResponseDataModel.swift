import Foundation

/// Wire representation of the backend vehicle payload. Kept separate from the domain model
/// so backend shape changes stay isolated in the mapping layer.
struct VehicleResponseDataModel: Codable, Sendable {
    struct FieldModel: Codable, Sendable {
        let key: String
        let value: String?
        let status: String
    }

    let fields: [FieldModel]
}
