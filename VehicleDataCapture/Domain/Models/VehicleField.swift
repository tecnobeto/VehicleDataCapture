import Foundation

/// Identifies a vehicle field. Adding a new field is a single case here plus a display name.
enum VehicleFieldKey: String, Codable, Sendable, CaseIterable, Identifiable {
    case vin
    case year
    case make
    case model

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .vin: return "VIN"
        case .year: return "Year"
        case .make: return "Make"
        case .model: return "Model"
        }
    }
}

/// A reviewable vehicle field: its current value and trust status.
struct VehicleField: Identifiable, Sendable, Equatable {
    let key: VehicleFieldKey
    var value: String?
    var status: FieldStatus

    var id: VehicleFieldKey { key }

    var displayName: String { key.displayName }
    var isEditable: Bool { status.isEditable }
    var isConfirmed: Bool { status == .confirmed }
}
