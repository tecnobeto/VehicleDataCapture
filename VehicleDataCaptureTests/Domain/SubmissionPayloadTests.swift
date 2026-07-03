import Testing
@testable import VehicleDataCapture

struct SubmissionPayloadTests {
    @Test func derivesFieldsFromState() {
        let fields = [
            VehicleField(key: .vin, value: "V", status: .confirmed),
            VehicleField(key: .model, value: nil, status: .missing)
        ]
        let payload = SubmissionPayload(fields: fields, evidence: [])

        #expect(payload.fields == [
            .init(key: "vin", value: "V", status: "confirmed"),
            .init(key: "model", value: nil, status: "missing")
        ])
    }

    @Test func derivesEvidenceCompletionAndReference() {
        let evidence = [
            EvidenceStep(kind: .vinPlate, isImageSelected: true, imageReference: "s3://a"),
            EvidenceStep(kind: .odometer, isImageSelected: false, imageReference: nil)
        ]
        let payload = SubmissionPayload(fields: [], evidence: evidence)

        #expect(payload.evidence == [
            .init(kind: "vinPlate", completed: true, imageReference: "s3://a"),
            .init(kind: "odometer", completed: false, imageReference: nil)
        ])
    }
}
