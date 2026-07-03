import Testing
@testable import VehicleDataCapture

struct VehicleFieldValidatorTests {
    // Pin the year so year-range rules are deterministic.
    let validator = VehicleFieldValidator(currentYear: 2026)

    @Test func emptyOrBlankValueIsMissing() {
        #expect(validator.status(for: .vin, value: "") == .missing)
        #expect(validator.status(for: .make, value: "   ") == .missing)
        #expect(validator.status(for: .year, value: nil) == .missing)
    }

    @Test func vinMustBeSeventeenAlphanumerics() {
        #expect(validator.status(for: .vin, value: "1HGCM82633A004352") == .confirmed) // 17 chars
        #expect(validator.status(for: .vin, value: "TOOSHORT") == .invalid)
        #expect(validator.status(for: .vin, value: "1HGCM82633A00435!") == .invalid) // non-alphanumeric
    }

    @Test func yearWithinRangeIsConfirmed() {
        #expect(validator.status(for: .year, value: "2019") == .confirmed)
        #expect(validator.status(for: .year, value: "1900") == .confirmed)
        #expect(validator.status(for: .year, value: "2027") == .confirmed) // currentYear + 1
    }

    @Test func yearOutOfRangeOrNonNumericIsInvalid() {
        #expect(validator.status(for: .year, value: "1899") == .invalid)
        #expect(validator.status(for: .year, value: "2028") == .invalid)
        #expect(validator.status(for: .year, value: "abcd") == .invalid)
    }

    @Test func makeAndModelJustNeedText() {
        #expect(validator.status(for: .make, value: "Honda") == .confirmed)
        #expect(validator.status(for: .model, value: "Civic") == .confirmed)
    }
}
