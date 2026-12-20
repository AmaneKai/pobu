import AppKit
import Testing

@testable import PobuCore

@Test func returnsAnswerWithEqualSymbol() throws {
    let results = try #require(MathProvider().answer(for: "956*23.94"))
    #expect(results.count == 1)
    #expect(results[0].title == "22886.64")
    #expect(results[0].icon == .symbol("equal"))
    #expect(results[0].copyText == "22886.64")
}

@Test func roundingNoiseIsHidden() throws {
    let results = try #require(MathProvider().answer(for: "0.1+0.2"))
    #expect(results[0].title == "0.3")
}

@Test func showsNothingForBadInputPlainNumbersAndWords() {
    let provider = MathProvider()
    for query in ["5--", "((", "1/0", "42", "pi", "e", "safari", "vsc", ""] {
        #expect(provider.answer(for: query) == nil, "\(query)")
    }
}

@MainActor
@Test func actionCopiesAnswer() throws {
    var copied: [String] = []
    let provider = MathProvider(copy: { copied.append($0) })
    let results = try #require(provider.answer(for: "2+3*4"))
    results[0].action()
    #expect(copied == ["14"])
}

@Test func captionsNameTheOperationAndSpellTheAnswer() {
    #expect(MathCaptions.operation("4 + 23") == "Sum")
    #expect(MathCaptions.operation("-5 * 2") == "Product")
    #expect(MathCaptions.operation("1+2*3") == "Expression")
    #expect(MathCaptions.words(27) == "Twenty-Seven")
    #expect(MathCaptions.words(2.5) == nil)
}
