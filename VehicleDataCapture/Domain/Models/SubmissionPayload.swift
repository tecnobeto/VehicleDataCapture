import Foundation

/// The final payload handed to the backend. Derived entirely from the capture state
/// (fields + evidence), never stored separately, so it can never drift from the app state.
struct SubmissionPayload: Codable, Sendable, Equatable {
    struct Field: Codable, Sendable, Equatable {
        let key: String
        let value: String?
        let status: String
    }

    struct Evidence: Codable, Sendable, Equatable {
        let kind: String
        let completed: Bool
        /// Image identifier / mock upload reference. Nil if the step is not complete.
        let imageReference: String?
    }
    
    /// Main
    let fields: [Field]
    let evidence: [Evidence]
}

extension SubmissionPayload {
    /// Derive the payload from the current capture state.
    init(fields: [VehicleField], evidence: [EvidenceStep]) {
        self.fields = fields.map {
            Field(key: $0.key.rawValue, value: $0.value, status: $0.status.rawValue)
        }
        self.evidence = evidence.map {
            Evidence(kind: $0.kind.rawValue, completed: $0.isComplete, imageReference: $0.imageReference)
        }
    }
}

/// Backend acknowledgement of a successful submission.
struct SubmissionResult: Sendable, Equatable {
    let confirmationID: String
}
