import Foundation
import os

/// The short labels shown under a calculation.
enum MathCaptions {
    private static let operationNames: [Character: String] = [
        "+": "Sum", "-": "Difference", "*": "Product", "×": "Product", "x": "Product",
        "/": "Quotient", "^": "Power", "%": "Remainder",
    ]

    private static let spellOutFormatter: OSAllocatedUnfairLock<NumberFormatter> = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        formatter.locale = Locale(identifier: "en_US")
        return OSAllocatedUnfairLock(initialState: formatter)
    }()

    /// Names the operation if the input uses only one kind, ignoring signs such as `-5`.
    static func operation(_ input: String) -> String {
        var names = Set<String>()
        var previous: Character?
        for character in input.lowercased() where !character.isWhitespace {
            let followsValue = previous.map { $0.isNumber || ")ie.".contains($0) } ?? false
            if followsValue, let name = operationNames[character] {
                names.insert(name)
            }
            previous = character
        }
        return names.count == 1 ? names.first! : "Expression"
    }

    /// Spells out whole numbers below a billion, such as "Twenty-Seven".
    static func words(_ value: Double) -> String? {
        guard value == value.rounded(), abs(value) < 1e9 else { return nil }
        return spellOutFormatter.withLock {
            $0.string(from: NSNumber(value: value))?.capitalized
        }
    }
}
