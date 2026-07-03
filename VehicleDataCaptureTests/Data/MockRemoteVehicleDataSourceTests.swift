import Foundation
import Testing
@testable import VehicleDataCapture

struct MockRemoteVehicleDataSourceTests {

    @Test func fetchReturnsSeedFieldsWhenNoFailure() async throws {
        let mock = MockRemoteVehicleDataSource(latency: .zero)
        let vehicle = try await mock.fetchVehicle()
        #expect(vehicle.fields.count == 4)
        #expect(vehicle.fields.contains { $0.key == "vin" })
    }

    @Test func loadFailureThrowsConfiguredError() async {
        let mock = MockRemoteVehicleDataSource(latency: .zero, failures: [.load: .network])
        await #expect(throws: MockRemoteVehicleDataSource.MockError.self) {
            _ = try await mock.fetchVehicle()
        }
    }

    @Test func uploadFailureIsIsolatedToUpload() async throws {
        let mock = MockRemoteVehicleDataSource(latency: .zero, failures: [.upload: .timeout])
        await #expect(throws: MockRemoteVehicleDataSource.MockError.self) {
            _ = try await mock.uploadEvidenceImage(Data(), kind: "vinPlate")
        }
        // Other operations still succeed.
        _ = try await mock.fetchVehicle()
    }

    @Test func submitFailureThrowsConfiguredError() async {
        let mock = MockRemoteVehicleDataSource(latency: .zero, failures: [.submit: .server])
        await #expect(throws: MockRemoteVehicleDataSource.MockError.self) {
            _ = try await mock.submit(SubmissionPayload.emptyTest)
        }
    }

    @Test func succeedsWhenNoFailureConfigured() async throws {
        let mock = MockRemoteVehicleDataSource(latency: .zero)
        let key = try await mock.uploadEvidenceImage(Data(), kind: "odometer")
        #expect(key.contains("odometer"))
        let response = try await mock.submit(SubmissionPayload.emptyTest)
        #expect(response.confirmationId.isEmpty == false)
    }
}
