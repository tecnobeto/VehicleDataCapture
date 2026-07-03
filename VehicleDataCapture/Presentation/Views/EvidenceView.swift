import SwiftUI
import PhotosUI

/// Section 2: guided evidence capture. Each required step shows, per the spec:
/// title, short instruction, current completion status, an attach/select action,
/// and a preview or an indication that an image was selected.
struct EvidenceView: View {
    let model: VehicleCaptureViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Evidence")
                .font(.title3).fontWeight(.semibold)

            ForEach(model.evidence, id: \.kind) { step in
                EvidenceStepRow(model: model, step: step)
            }
        }
    }
}

private struct EvidenceStepRow: View {
    let model: VehicleCaptureViewModel
    let step: EvidenceStep

    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    /// Presentation-only preview. The domain stores a reference, never the image bytes.
    @State private var preview: Image?

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Title, short instruction, and current completion status.
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(step.title).font(.subheadline).fontWeight(.medium)
                    Text(step.instruction).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(
                    text: step.isComplete ? "Attached" : "Required",
                    color: step.isComplete ? .green : .orange
                )
            }

            // Preview if we have the picked image; otherwise an explicit indication when complete.
            if let preview {
                preview
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 140)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else if step.isComplete {
                Label("Image selected", systemImage: "photo")
                    .font(.caption)
                    .foregroundStyle(.green)
            }

            // Attach from the photo library, or take a new photo with the camera.
            HStack(spacing: 12) {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label(step.isComplete ? "Replace" : "Library", systemImage: "photo.on.rectangle")
                }

                if cameraAvailable {
                    Button {
                        showCamera = true
                    } label: {
                        Label("Camera", systemImage: "camera")
                    }
                }
            }

            // VIN read from the plate photo, offered as a suggestion for the VIN review field.
            if step.kind == .vinPlate, let vin = model.detectedVIN {
                HStack(spacing: 8) {
                    Label("Detected VIN: \(vin)", systemImage: "text.viewfinder")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    Button("Apply") { model.applyDetectedVIN() }
                        .font(.caption).buttonStyle(.bordered)
                }
            }
        }
        .padding(.vertical, 6)
        .task(id: pickerItem) { await handleLibraryPick() }
        .sheet(isPresented: $showCamera) {
            CameraPicker { image in apply(image) }
                .ignoresSafeArea()
        }
    }

    private func handleLibraryPick() async {
        guard let pickerItem,
              let data = try? await pickerItem.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        apply(image)
    }

    /// Resize + compress (platform judgment), keep a local preview, and hand the bytes to the
    /// view model. The actual upload is deferred to submit; the VIN plate also runs OCR.
    private func apply(_ image: UIImage) {
        let resized = image.resized(maxDimension: 1600)
        preview = Image(uiImage: resized)
        guard let uploadData = resized.jpegData(compressionQuality: 0.8) else { return }

        model.selectEvidenceImage(uploadData, for: step.kind)
        if step.kind == .vinPlate {
            Task { await model.detectVIN(in: uploadData) }
        }
    }
}
