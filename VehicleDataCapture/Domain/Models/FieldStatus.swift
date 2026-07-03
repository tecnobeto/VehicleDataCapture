import Foundation

/// Trust level of a single vehicle field, provided by the backend and updated as the user reviews.
enum FieldStatus: String, Codable, Sendable, CaseIterable {
    /// Trusted. Shown read only.
    case confirmed
    /// Backend is unsure. Editable, requires user attention before submit.
    case needsReview
    /// No value. Editable, requires user attention before submit.
    case missing
    /// User entered a value that failed validation. Editable.
    case invalid

    /// Whether the UI should allow editing this field.
    var isEditable: Bool {
        switch self {
        case .confirmed: return false
        case .needsReview, .missing, .invalid: return true
        }
    }
}
