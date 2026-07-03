import Foundation
import Testing
@testable import VehicleDataCapture

@MainActor
struct VehicleCaptureViewModelTests {
    private func makeViewModel(vin: String?) -> VehicleCaptureViewModel {
        VehicleCaptureViewModel(
            repository: SpyVehicleRepository(),
            recognizer: StubVINTextRecognizer(vin: vin)
        )
    }

    @Test func detectVINPopulatesSuggestion() async {
        let vm = makeViewModel(vin: "1HGCM82633A004352")
        await vm.detectVIN(in: Data())
        #expect(vm.detectedVIN == "1HGCM82633A004352")
    }

    @Test func applyDetectedVINFillsFieldAndReturnsToNeedsReview() async {
        let vm = makeViewModel(vin: "1HGCM82633A004352")
        vm.fields = [VehicleField(key: .vin, value: "OLD", status: .confirmed)]

        await vm.detectVIN(in: Data())
        vm.applyDetectedVIN()

        let vin = vm.fields.first { $0.key == .vin }
        #expect(vin?.value == "1HGCM82633A004352")
        #expect(vin?.status == .needsReview)
    }

    @Test func applyDetectedVINDoesNothingWhenNoDetection() async {
        let vm = makeViewModel(vin: nil)
        vm.fields = [VehicleField(key: .vin, value: "OLD", status: .confirmed)]

        await vm.detectVIN(in: Data())
        vm.applyDetectedVIN()

        let vin = vm.fields.first { $0.key == .vin }
        #expect(vin?.value == "OLD")
        #expect(vin?.status == .confirmed)
    }
}
