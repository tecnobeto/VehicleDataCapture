import Testing
@testable import VehicleDataCapture

struct VINTextRecognizerTests {
    @Test func findsSeventeenCharacterToken() {
        let strings = ["Make: Honda", "1HGCM82633A004352", "noise"]
        #expect(VisionVINTextRecognizer.vinCandidate(in: strings) == "1HGCM82633A004352")
    }

    @Test func stripsNonAlphanumericsAndUppercases() {
        // 17 alphanumerics split by spaces/punctuation, lowercase.
        #expect(VisionVINTextRecognizer.vinCandidate(in: ["1hgcm 82633 a004352"]) == "1HGCM82633A004352")
    }

    @Test func returnsNilWhenNoSeventeenCharToken() {
        #expect(VisionVINTextRecognizer.vinCandidate(in: ["SHORT", "also short", ""]) == nil)
    }
}
