import Testing

@testable import PobuCore

private func value(_ input: String) -> Double? {
    MathParser.evaluate(input)?.value
}

@Test func basicPrecedence() {
    #expect(value("2+3*4") == 14)
    #expect(value("(2+3)*4") == 20)
    #expect(value("10-4-3") == 3)
    #expect(value("8/2/2") == 2)
    #expect(value("956*23.94") == 22886.64)
}

@Test func badOrIncompleteInputGivesNil() {
    for input in [
        "", "   ", "5--", "((", "1/0", "5+", "*3", "(1", "1)", "2 3", "abc", "sqrt", "sqrt(",
        "1..2", "0/0",
    ] {
        #expect(value(input) == nil, "\(input)")
    }
    #expect(value("sqrt(-1)") == nil)
    #expect(value("5%0") == nil)
}

@Test func signsAndAlternateOperators() {
    #expect(value("5--3") == 8)
    #expect(value("-3+5") == 2)
    #expect(value("2x3") == 6)
    #expect(value("2 × 3") == 6)
    #expect(value("1,000+1") == 1001)
}

@Test func powerBindsTightestAndGroupsRight() {
    #expect(value("2^3^2") == 512)
    #expect(value("-2^2") == -4)
    #expect(value("(-2)^2") == 4)
    #expect(value("2^-1") == 0.5)
    #expect(value("2*3^2") == 18)
}

@Test func percentIsRemainder() {
    #expect(value("10%3") == 1)
    #expect(value("7.5%2") == 1.5)
}

@Test func constantsAndFunctions() {
    #expect(value("pi") == Double.pi)
    #expect(value("2*PI") == 2 * Double.pi)
    #expect(value("sqrt(16)") == 4)
    #expect(value("abs(-3)") == 3)
    #expect(value("round(2.5)") == 3)
    #expect(value("floor(2.9)") == 2)
    #expect(value("ceil(2.1)") == 3)
    #expect(value("log(1000)") == 3)
    #expect(value("ln(e)") == 1)
    #expect(value("sin(0)") == 0)
    #expect(value("cos(0)") == 1)
    #expect(value("tan(0)") == 0)
    #expect(value("sqrt(9)+1") == 4)
}

@Test func literalDetection() {
    #expect(MathParser.evaluate("42")?.isLiteral == true)
    #expect(MathParser.evaluate("pi")?.isLiteral == true)
    #expect(MathParser.evaluate("1+1")?.isLiteral == false)
    #expect(MathParser.evaluate("(5)")?.isLiteral == false)
}

@Test func formatting() {
    #expect(MathParser.format(0.1 + 0.2) == "0.3")
    #expect(MathParser.format(22886.64) == "22886.64")
    #expect(MathParser.format(14) == "14")
    #expect(MathParser.format(-0.0) == "0")
    #expect(MathParser.format(1.0 / 3.0) == "0.3333333333")
    #expect(MathParser.format(12_345_678_901) == "12345678900")
    #expect(MathParser.format(Double.pi) == "3.141592654")
}
