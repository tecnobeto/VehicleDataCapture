import Testing
@testable import VehicleDataCapture

struct FieldStatusTests {
    @Test func confirmedIsNotEditable() {
        #expect(FieldStatus.confirmed.isEditable == false)
    }

    @Test(arguments: [FieldStatus.needsReview, .missing, .invalid])
    func nonConfirmedIsEditable(_ status: FieldStatus) {
        #expect(status.isEditable)
    }
}

struct VehicleFieldTests {
    @Test func isConfirmedReflectsStatus() {
        #expect(VehicleField(key: .vin, value: "x", status: .confirmed).isConfirmed)
        #expect(VehicleField(key: .vin, value: "x", status: .missing).isConfirmed == false)
    }

    @Test func isEditableFollowsStatus() {
        #expect(VehicleField(key: .make, value: nil, status: .needsReview).isEditable)
        #expect(VehicleField(key: .make, value: "Honda", status: .confirmed).isEditable == false)
    }
}

struct EvidenceStepTests {
    @Test func requiredStepsCoverAllKindsAndStartIncomplete() {
        let steps = EvidenceStep.requiredSteps
        #expect(steps.map(\.kind) == EvidenceKind.allCases)
        #expect(steps.allSatisfy { !$0.isComplete })
    }

    @Test func isCompleteWhenImageSelected() {
        var step = EvidenceStep(kind: .odometer)
        #expect(step.isComplete == false)
        step.isImageSelected = true
        #expect(step.isComplete)
    }
}
