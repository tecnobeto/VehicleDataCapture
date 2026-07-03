import SwiftUI

/// Root of the guided flow. Owns the view model, handles load / failure states,
/// and composes the three sibling sections that all read the same single source of truth.
struct VehicleCaptureFlowView: View {
    @State private var model: VehicleCaptureViewModel

    init(repository: VehicleRepository) {
        _model = State(initialValue: VehicleCaptureViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Vehicle capture")
        }
        .dismissKeyboardOnTap()
        .task { await model.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.loadState {
        case .loading:
            ProgressView("Loading vehicle data…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .failed(let message):
            ContentUnavailableView {
                Label(message, systemImage: "exclamationmark.triangle")
            } actions: {
                Button("Retry") { Task { await model.load() } }
            }

        case .loaded:
            loadedContent
        }
    }

    private var loadedContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                ReviewView(model: model)
                EvidenceView(model: model)
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            SubmitView(model: model)
        }
        .alert("Submitted", isPresented: submittedBinding) {
            Button("Start new capture") { Task { await model.reset() } }
        } message: {
            if case .succeeded(let id) = model.submitState {
                Text("Confirmation: \(id)\n\nThe form will be reset for a new capture.")
            }
        }
    }

    private var submittedBinding: Binding<Bool> {
        Binding(
            get: { if case .succeeded = model.submitState { true } else { false } },
            set: { _ in }
        )
    }
}

#Preview("Happy path") {
    VehicleCaptureFlowView(repository: VehicleRepositoryImpl(remote: MockRemoteVehicleDataSource()))
}

#Preview("Load failure") {
    VehicleCaptureFlowView(
        repository: VehicleRepositoryImpl(remote: MockRemoteVehicleDataSource(failures: [.load: .network]))
    )
}

#Preview("Submit failure") {
    VehicleCaptureFlowView(
        repository: VehicleRepositoryImpl(remote: MockRemoteVehicleDataSource(failures: [.submit: .server]))
    )
}
