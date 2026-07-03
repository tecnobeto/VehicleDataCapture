import Foundation

/// Wire representation of the backend acknowledgement returned after a submission.
struct SubmissionResponseDataModel: Codable, Sendable {
    let confirmationId: String
}
