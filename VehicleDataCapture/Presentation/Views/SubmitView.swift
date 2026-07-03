import SwiftUI

/// Section 3: the submit gate. Disabled until the whole capture is valid; shows submit progress and errors.
struct SubmitView: View {
    let model: VehicleCaptureViewModel

    private var isSubmitting: Bool { model.submitState == .submitting }

    var body: some View {
        VStack(spacing: 8) {
            if case .failed(let message) = model.submitState {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                Task { await model.submit() }
            } label: {
                HStack(spacing: 8) {
                    if isSubmitting { ProgressView() }
                    Text(isSubmitting ? "Submitting…" : "Submit")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!model.canSubmit || isSubmitting)
        }
        .padding()
        .background(.bar)
    }
}
