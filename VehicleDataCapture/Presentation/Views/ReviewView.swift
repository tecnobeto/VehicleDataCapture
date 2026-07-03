import SwiftUI

/// Section 1: review backend-provided fields. Confirmed fields are read only;
/// needsReview / missing / invalid fields are editable and flagged for attention.
struct ReviewView: View {
    let model: VehicleCaptureViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Vehicle data")
                .font(.title3).fontWeight(.semibold)

            ForEach(model.fields) { field in
                FieldRow(model: model, field: field)
            }
        }
    }
}

private struct FieldRow: View {
    let model: VehicleCaptureViewModel
    let field: VehicleField

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(field.displayName)
                    .font(.subheadline).fontWeight(.medium)
                Spacer()
                StatusPill(text: field.status.label, color: field.status.color)
            }

            if field.isEditable {
                HStack(spacing: 8) {
                    TextField(field.displayName, text: Binding(
                        get: { field.value ?? "" },
                        set: { model.updateFieldValue(field.key, value: $0) }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(field.key == .year ? .numberPad : .default)
                    .autocorrectionDisabled()

                    Button("Confirm") { model.confirmField(field.key) }
                        .buttonStyle(.bordered)
                        .disabled(!model.canConfirm(field.key))
                }
            } else {
                Text(field.value ?? "—")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
