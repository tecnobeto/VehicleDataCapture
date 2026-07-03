import Testing
@testable import VehicleDataCapture

struct SubmitCaptureUseCaseTests {

    private func confirmedFields() -> [VehicleField] {
        VehicleFieldKey.allCases.map { VehicleField(key: $0, value: "x", status: .confirmed) }
    }

    private func completeEvidence() -> [EvidenceStep] {
        EvidenceKind.allCases.map { EvidenceStep(kind: $0, isImageSelected: true, imageReference: "r") }
    }

    @Test func canSubmitWhenEverythingConfirmedAndComplete() {
        let sut = SubmitCaptureUseCase(repository: SpyVehicleRepository())
        #expect(sut.canSubmit(fields: confirmedFields(), evidence: completeEvidence()))
    }

    @Test func cannotSubmitWithAnUnconfirmedField() {
        let sut = SubmitCaptureUseCase(repository: SpyVehicleRepository())
        var fields = confirmedFields()
        fields[0].status = .needsReview
        #expect(sut.canSubmit(fields: fields, evidence: completeEvidence()) == false)
    }

    @Test func cannotSubmitWithIncompleteEvidence() {
        let sut = SubmitCaptureUseCase(repository: SpyVehicleRepository())
        var evidence = completeEvidence()
        evidence[0].isImageSelected = false
        #expect(sut.canSubmit(fields: confirmedFields(), evidence: evidence) == false)
    }

    @Test func throwsIncompleteAndDoesNotSubmitWhenInvalid() async {
        let repo = SpyVehicleRepository()
        let sut = SubmitCaptureUseCase(repository: repo)
        var fields = confirmedFields()
        fields[0].status = .needsReview // one unconfirmed field makes the capture unsubmittable

        do {
            _ = try await sut(fields: fields, evidence: completeEvidence())
            Issue.record("Expected SubmitCaptureError.incomplete")
        } catch SubmitCaptureError.incomplete {
            // expected
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
        #expect(repo.submittedPayloads.isEmpty)
    }

    @Test func submitsDerivedPayloadAndReturnsResult() async throws {
        let repo = SpyVehicleRepository()
        repo.stubbedResult = SubmissionResult(confirmationID: "CONF-9")
        let sut = SubmitCaptureUseCase(repository: repo)

        let result = try await sut(fields: confirmedFields(), evidence: completeEvidence())

        #expect(result.confirmationID == "CONF-9")
        #expect(repo.submittedPayloads.count == 1)
        #expect(repo.submittedPayloads.first?.fields.count == VehicleFieldKey.allCases.count)
        #expect(repo.submittedPayloads.first?.evidence.count == EvidenceKind.allCases.count)
    }

    @Test func wrapsRepositoryErrorAsSubmissionFailed() async {
        let repo = SpyVehicleRepository()
        repo.submitError = TestError.boom
        let sut = SubmitCaptureUseCase(repository: repo)
        do {
            _ = try await sut(fields: confirmedFields(), evidence: completeEvidence())
            Issue.record("Expected SubmitCaptureError.submissionFailed")
        } catch SubmitCaptureError.submissionFailed {
            // expected
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
