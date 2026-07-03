import Foundation

/// A required evidence step. Adding a new required step is a single case here plus its copy.
enum EvidenceKind: String, Codable, CaseIterable {
    case vinPlate
    case odometer
    case exteriorPhoto

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vinPlate: return "VIN plate"
        case .odometer: return "Odometer"
        case .exteriorPhoto: return "Exterior photo"
        }
    }

    var instruction: String {
        switch self {
        case .vinPlate: return "Photograph the VIN plate (door jamb or dashboard)."
        case .odometer: return "Photograph the odometer with the reading visible."
        case .exteriorPhoto: return "Photograph the full exterior at a front three-quarter angle."
        }
    }
}

/// One step in the guided evidence capture flow.
/// Selection and upload are two phases: the user selects an image (bytes held by the view model),
/// then at submit the image is uploaded and `imageReference` (the object key) is set.
/// No raw bytes cross the domain boundary.
struct EvidenceStep: Equatable {
    let kind: EvidenceKind
    /// The user has chosen an image for this step. Upload is deferred to submit.
    var isImageSelected: Bool = false
    /// Object key returned by the upload; set at submit time.
    var imageReference: String? = nil

    var id: EvidenceKind { kind }

    var title: String { kind.title }
    var instruction: String { kind.instruction }

    /// Completion for gating: an image has been provided (upload happens at submit).
    var isComplete: Bool { isImageSelected }
}

extension EvidenceStep {
    /// The required steps for every capture. Evidence steps are app-defined, not backend-provided.
    static var requiredSteps: [EvidenceStep] {
        EvidenceKind.allCases.map { EvidenceStep(kind: $0) }
    }
}
