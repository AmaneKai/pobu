import Foundation

/// Reads phrases like `time in tokyo`, `japan local time` and `tokyo time`.
enum TimeParser {
    /// Returns the place asked about, or `nil` for other text and unknown places.
    static func parse(_ input: String) -> Place? {
        let text = input.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")

        if text.hasPrefix("time in ") {
            return CityTable.place(named: String(text.dropFirst("time in ".count)))
        }
        for suffix in [" local time", " time"] where text.hasSuffix(suffix) {
            return CityTable.place(named: String(text.dropLast(suffix.count)))
        }
        return nil
    }
}
