import SwiftUI

/// A small capsule status label used across the flow (field status, evidence completion).
struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2).fontWeight(.semibold)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
            .accessibilityLabel("Status: \(text)")
    }
}

/// Presentation-only display mapping for a field status. Kept out of the domain because
/// `Color` is SwiftUI and the domain stays pure Swift.
extension FieldStatus {
    var label: String {
        switch self {
        case .confirmed: "Confirmed"
        case .needsReview: "Needs review"
        case .missing: "Missing"
        case .invalid: "Invalid"
        }
    }

    var color: Color {
        switch self {
        case .confirmed: .green
        case .needsReview: .orange
        case .missing, .invalid: .red
        }
    }
}
