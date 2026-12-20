import AppKit
import Testing

@testable import PobuCore

private func parsed(_ input: String) -> UnitParser.Parsed? {
    UnitParser.parse(input)
}

@Test func parsesInputWithATarget() {
    #expect(parsed("32 ft to m") == .init(value: 32, from: .feet, to: .meters))
    #expect(parsed("5 km in miles") == .init(value: 5, from: .kilometers, to: .miles))
    #expect(parsed("340K -> F") == .init(value: 340, from: .kelvin, to: .fahrenheit))
    #expect(parsed("340K->F") == .init(value: 340, from: .kelvin, to: .fahrenheit))
}

@Test func parsesInputWithoutATarget() {
    #expect(parsed("25 lbs") == .init(value: 25, from: .pounds, to: .kilograms))
    #expect(parsed("98.8F") == .init(value: 98.8, from: .fahrenheit, to: .celsius))
    #expect(parsed("54 yards") == .init(value: 54, from: .yards, to: .meters))
}

@Test func caseSpacingAndNegativesDoNotMatter() {
    #expect(parsed("-40C") == .init(value: -40, from: .celsius, to: .fahrenheit))
    #expect(parsed("32 FT TO M") == .init(value: 32, from: .feet, to: .meters))
    #expect(parsed("32ft") == .init(value: 32, from: .feet, to: .meters))
    #expect(parsed("1 foot") == .init(value: 1, from: .feet, to: .meters))
    #expect(parsed("2 feet") == .init(value: 2, from: .feet, to: .meters))
}

@Test func inMeansInchesAfterTheNumberAndToBetweenUnits() {
    #expect(parsed("5 in") == .init(value: 5, from: .inches, to: .centimeters))
    #expect(parsed("5 in in cm") == .init(value: 5, from: .inches, to: .centimeters))
    #expect(parsed("5 in to cm") == .init(value: 5, from: .inches, to: .centimeters))
}

@Test func everyUnitHasADefaultOfTheSameKind() {
    for unit in MeasureUnit.allCases {
        #expect(unit.defaultTarget.kind == unit.kind)
    }
}

@Test func badInputGivesNil() {
    for input in [
        "", "5", "ft", "abc", "5 kg to m", "32 ft to", "32 ft to xyz", "32 ft m", "5 xyz",
        "5 ft to m to km", "5+5", "2 x 3", "safari",
    ] {
        #expect(parsed(input) == nil, "\(input)")
    }
}

@Test func convertsWithMeasurement() {
    #expect(abs(UnitParser.convert(32, from: .feet, to: .meters) - 9.7536) < 1e-9)
    #expect(abs(UnitParser.convert(340, from: .kelvin, to: .fahrenheit) - 152.33) < 1e-9)
    #expect(abs(UnitParser.convert(-40, from: .celsius, to: .fahrenheit) + 40) < 1e-9)
}

@Test func roundsToTwoDecimals() {
    #expect(UnitParser.formatResult(9.7536) == "9.75")
    #expect(UnitParser.formatResult(10) == "10")
    #expect(UnitParser.formatResult(2.50) == "2.5")
    #expect(UnitParser.formatResult(-0.001) == "0")
}

@Test func providerReturnsAUnitsCard() throws {
    let result = try #require(UnitProvider().answer(for: "32 ft to m")?.first)
    #expect(result.title == "9.75 m")
    #expect(result.copyText == "9.75 m")
    #expect(result.card?.label == "Units")
    #expect(result.card?.input == "32 ft")
    #expect(result.card?.inputCaption == "Feet")
    #expect(result.card?.answerCaption == "Meters")
}

@Test func providerShowsNothingForOtherInput() {
    let provider = UnitProvider()
    for query in ["5 kg to m", "32 ft to", "42", "safari", ""] {
        #expect(provider.answer(for: query) == nil, "\(query)")
    }
}

@Test func mathCardKeepsItsCalculatorLabel() throws {
    let result = try #require(MathProvider().answer(for: "2+2")?.first)
    #expect(result.card?.label == "Calculator")
}

@MainActor
@Test func actionCopiesResult() throws {
    var copied: [String] = []
    let provider = UnitProvider(copy: { copied.append($0) })
    try #require(provider.answer(for: "98.8F")).first?.action()
    #expect(copied == ["37.11 °C"])
}

@MainActor
@Test func unitsComeAfterMathAndBeforeApps() {
    _ = NSApplication.shared
    let apps = [AppEntry(name: "5 ft Pad", url: URL(fileURLWithPath: "/Applications/Pad.app"))]
    let controller = BarController(providers: [
        MathProvider(), UnitProvider(), AppProvider(apps: apps),
    ])
    controller.updateQuery("5 ft")
    #expect(controller.results.map(\.title) == ["1.52 m", "5 ft Pad"])
}
