import Foundation

/// Per-field value rules. Used when the user edits a field to recompute its `FieldStatus`.
/// Pure and injectable (currentYear) so it is trivially unit testable.
struct VehicleFieldValidator: Sendable {
    let currentYear: Int

    init(currentYear: Int = Calendar.current.component(.year, from: Date())) {
        self.currentYear = currentYear
    }

    /// Map an edited value to a status: `.missing` when empty, `.confirmed` when valid, `.invalid` otherwise.
    func status(for key: VehicleFieldKey, value: String?) -> FieldStatus {
        let trimmed = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .missing }
        return isValid(key, trimmed) ? .confirmed : .invalid
    }

    private func isValid(_ key: VehicleFieldKey, _ value: String) -> Bool {
        switch key {
        case .vin:
            return value.count == 17 && value.allSatisfy(\.isLetterOrNumber)
        case .year:
            guard let year = Int(value) else { return false }
            return (1900...(currentYear + 1)).contains(year)
        case .make, .model:
            return true
        }
    }
}

private extension Character {
    var isLetterOrNumber: Bool { isLetter || isNumber }
}
