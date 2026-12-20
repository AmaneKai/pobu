import Foundation

/// A unit the launcher can convert, such as feet or Celsius.
enum MeasureUnit: Sendable, Equatable, CaseIterable {
    case millimeters, centimeters, meters, kilometers, inches, feet, yards, miles
    case grams, kilograms, ounces, pounds
    case celsius, fahrenheit, kelvin

    enum Kind: Sendable, Equatable {
        case length, weight, temperature
    }

    var kind: Kind {
        switch self {
        case .millimeters, .centimeters, .meters, .kilometers, .inches, .feet, .yards, .miles:
            .length
        case .grams, .kilograms, .ounces, .pounds:
            .weight
        case .celsius, .fahrenheit, .kelvin:
            .temperature
        }
    }

    /// The full name shown in the card's tag.
    var label: String {
        switch self {
        case .millimeters: "Millimeters"
        case .centimeters: "Centimeters"
        case .meters: "Meters"
        case .kilometers: "Kilometers"
        case .inches: "Inches"
        case .feet: "Feet"
        case .yards: "Yards"
        case .miles: "Miles"
        case .grams: "Grams"
        case .kilograms: "Kilograms"
        case .ounces: "Ounces"
        case .pounds: "Pounds"
        case .celsius: "Celsius"
        case .fahrenheit: "Fahrenheit"
        case .kelvin: "Kelvin"
        }
    }

    /// The short symbol written after a number.
    var symbol: String {
        switch self {
        case .millimeters: "mm"
        case .centimeters: "cm"
        case .meters: "m"
        case .kilometers: "km"
        case .inches: "in"
        case .feet: "ft"
        case .yards: "yd"
        case .miles: "mi"
        case .grams: "g"
        case .kilograms: "kg"
        case .ounces: "oz"
        case .pounds: "lb"
        case .celsius: "°C"
        case .fahrenheit: "°F"
        case .kelvin: "K"
        }
    }

    /// Used when the input has no target unit.
    var defaultTarget: MeasureUnit {
        switch self {
        case .miles: .kilometers
        case .kilometers: .miles
        case .feet: .meters
        case .meters: .feet
        case .inches: .centimeters
        case .centimeters: .inches
        case .millimeters: .inches
        case .yards: .meters
        case .pounds: .kilograms
        case .kilograms: .pounds
        case .ounces: .grams
        case .grams: .ounces
        case .fahrenheit: .celsius
        case .celsius: .fahrenheit
        case .kelvin: .celsius
        }
    }

    var dimension: Dimension {
        switch self {
        case .millimeters: UnitLength.millimeters
        case .centimeters: UnitLength.centimeters
        case .meters: UnitLength.meters
        case .kilometers: UnitLength.kilometers
        case .inches: UnitLength.inches
        case .feet: UnitLength.feet
        case .yards: UnitLength.yards
        case .miles: UnitLength.miles
        case .grams: UnitMass.grams
        case .kilograms: UnitMass.kilograms
        case .ounces: UnitMass.ounces
        case .pounds: UnitMass.pounds
        case .celsius: UnitTemperature.celsius
        case .fahrenheit: UnitTemperature.fahrenheit
        case .kelvin: UnitTemperature.kelvin
        }
    }

    /// Looks up a lowercase name, singular or plural.
    static func named(_ name: String) -> MeasureUnit? {
        aliases[name]
    }

    private static let aliases: [String: MeasureUnit] = [
        "mm": .millimeters, "millimeter": .millimeters, "millimeters": .millimeters,
        "millimetre": .millimeters, "millimetres": .millimeters,
        "cm": .centimeters, "centimeter": .centimeters, "centimeters": .centimeters,
        "centimetre": .centimeters, "centimetres": .centimeters,
        "m": .meters, "meter": .meters, "meters": .meters, "metre": .meters, "metres": .meters,
        "km": .kilometers, "kilometer": .kilometers, "kilometers": .kilometers,
        "kilometre": .kilometers, "kilometres": .kilometers,
        "in": .inches, "inch": .inches, "inches": .inches,
        "ft": .feet, "foot": .feet, "feet": .feet,
        "yd": .yards, "yds": .yards, "yard": .yards, "yards": .yards,
        "mi": .miles, "mile": .miles, "miles": .miles,
        "g": .grams, "gram": .grams, "grams": .grams,
        "kg": .kilograms, "kilogram": .kilograms, "kilograms": .kilograms,
        "oz": .ounces, "ounce": .ounces, "ounces": .ounces,
        "lb": .pounds, "lbs": .pounds, "pound": .pounds, "pounds": .pounds,
        "c": .celsius, "°c": .celsius, "celsius": .celsius,
        "f": .fahrenheit, "°f": .fahrenheit, "fahrenheit": .fahrenheit,
        "k": .kelvin, "kelvin": .kelvin,
    ]
}

/// Reads input like `32 ft to m`, `98.8F` or `5 in in cm`.
enum UnitParser {
    struct Parsed: Equatable {
        let value: Double
        let from: MeasureUnit
        let to: MeasureUnit
    }

    /// Returns `nil` for unknown or incompatible units and for unfinished input.
    static func parse(_ input: String) -> Parsed? {
        var text =
            input
            .lowercased()
            .replacingOccurrences(of: "->", with: " to ")
            .replacingOccurrences(of: "→", with: " to ")
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let (value, rest) = splitNumber(text) else { return nil }
        let words = rest.split(whereSeparator: \.isWhitespace).map(String.init)

        // The first word after the number is always a unit, so "5 in" means inches.
        // The second word is the separator, so "5 in in cm" works.
        guard let first = words.first, let from = MeasureUnit.named(first) else { return nil }

        switch words.count {
        case 1:
            return Parsed(value: value, from: from, to: from.defaultTarget)
        case 3:
            guard words[1] == "to" || words[1] == "in", let to = MeasureUnit.named(words[2]),
                to.kind == from.kind
            else { return nil }
            return Parsed(value: value, from: from, to: to)
        default:
            return nil
        }
    }

    /// Converts using Apple's `Measurement`.
    static func convert(_ value: Double, from: MeasureUnit, to: MeasureUnit) -> Double {
        Measurement(value: value, unit: from.dimension).converted(to: to.dimension).value
    }

    /// Rounds to 2 decimals and removes trailing zeros.
    static func formatResult(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        if text.contains(".") {
            while text.hasSuffix("0") { text.removeLast() }
            if text.hasSuffix(".") { text.removeLast() }
        }
        return text == "-0" ? "0" : text
    }

    private static func splitNumber(_ text: String) -> (Double, String)? {
        var digits = ""
        var index = text.startIndex
        if index < text.endIndex, text[index] == "-" || text[index] == "+" {
            digits.append(text[index])
            index = text.index(after: index)
        }
        var sawDigit = false
        while index < text.endIndex {
            let ch = text[index]
            if ch.isASCII && ch.isNumber {
                sawDigit = true
                digits.append(ch)
            } else if ch == "." {
                digits.append(ch)
            } else if ch != "," {
                break
            }
            index = text.index(after: index)
        }
        guard sawDigit, let value = Double(digits), value.isFinite else { return nil }
        return (value, String(text[index...]))
    }
}
