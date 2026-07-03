import Foundation
import Testing
@testable import VehicleDataCapture

struct VehicleRepositoryImplTests {

    @Test func loadMapsKnownFieldsToDomain() async throws {
        let remote = SpyRemoteVehicleDataSource()
        remote.stubbedVehicle = VehicleResponseDataModel(fields: [
            .init(key: "vin", value: "V", status: "confirmed"),
            .init(key: "make", value: "Honda", status: "needsReview")
        ])
        let repo = VehicleRepositoryImpl(remote: remote)

        let fields = try await repo.loadVehicle()

        #expect(fields.count == 2)
        #expect(fields[0].key == .vin)
        #expect(fields[0].status == .confirmed)
        #expect(fields[1].key == .make)
        #expect(fields[1].status == .needsReview)
    }

    @Test func loadTreatsUnknownStatusAsNeedsReview() async throws {
        let remote = SpyRemoteVehicleDataSource()
        remote.stubbedVehicle = VehicleResponseDataModel(fields: [
            .init(key: "vin", value: "V", status: "totally-unknown")
        ])
        let repo = VehicleRepositoryImpl(remote: remote)

        let fields = try await repo.loadVehicle()

        #expect(fields.first?.status == .needsReview)
    }

    @Test func loadDropsUnknownFieldKeys() async throws {
        let remote = SpyRemoteVehicleDataSource()
        remote.stubbedVehicle = VehicleResponseDataModel(fields: [
            .init(key: "vin", value: "V", status: "confirmed"),
            .init(key: "color", value: "red", status: "confirmed") // not a modeled field
        ])
        let repo = VehicleRepositoryImpl(remote: remote)

        let fields = try await repo.loadVehicle()

        #expect(fields.map(\.key) == [.vin])
    }

    @Test func uploadForwardsKindRawValue() async throws {
        let remote = SpyRemoteVehicleDataSource()
        let repo = VehicleRepositoryImpl(remote: remote)

        _ = try await repo.uploadEvidenceImage(Data(), for: .exteriorPhoto)

        #expect(remote.uploadedKinds == ["exteriorPhoto"])
    }

    @Test func submitMapsConfirmationID() async throws {
        let remote = SpyRemoteVehicleDataSource()
        remote.stubbedResponse = SubmissionResponseDataModel(confirmationId: "XYZ")
        let repo = VehicleRepositoryImpl(remote: remote)

        let result = try await repo.submit(SubmissionPayload.emptyTest)

        #expect(result.confirmationID == "XYZ")
    }
}
