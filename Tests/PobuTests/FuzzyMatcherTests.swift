import Testing

@testable import PobuCore

@Test func emptyQueryReturnsNil() {
    #expect(FuzzyMatcher.score(query: "", candidate: "Safari") == nil)
    #expect(FuzzyMatcher.score(query: "", candidate: "") == nil)
}

@Test func noMatchAndOutOfOrderReturnNil() {
    #expect(FuzzyMatcher.score(query: "xyz", candidate: "Safari") == nil)
    #expect(FuzzyMatcher.score(query: "cvs", candidate: "Visual Studio Code") == nil)
    #expect(FuzzyMatcher.score(query: "ba", candidate: "ab") == nil)
    #expect(FuzzyMatcher.score(query: "Safaris", candidate: "Safari") == nil)
}

@Test func caseInsensitiveSubsequenceMatches() {
    #expect(FuzzyMatcher.score(query: "vsc", candidate: "Visual Studio Code") != nil)
    #expect(FuzzyMatcher.score(query: "VSC", candidate: "Visual Studio Code") != nil)
    #expect(FuzzyMatcher.score(query: "sAfArI", candidate: "Safari") != nil)
}

@Test func prefixRanksHigherThanWordStartAndMidWord() throws {
    let exact = try #require(FuzzyMatcher.score(query: "code", candidate: "Code"))
    let prefix = try #require(FuzzyMatcher.score(query: "code", candidate: "CodeRunner"))
    let wordStart = try #require(FuzzyMatcher.score(query: "code", candidate: "Visual Studio Code"))
    let midWord = try #require(FuzzyMatcher.score(query: "code", candidate: "Xcode"))

    #expect(exact > prefix)
    #expect(prefix > wordStart)
    #expect(wordStart > midWord)
}

@Test func vscRankingPrefersPrefixThenWordStartsThenMidWord() throws {
    let prefix = try #require(FuzzyMatcher.score(query: "vsc", candidate: "VSCodium"))
    let wordStarts = try #require(FuzzyMatcher.score(query: "vsc", candidate: "Visual Studio Code"))
    let midWord = try #require(FuzzyMatcher.score(query: "vsc", candidate: "Avast Secure"))

    #expect(prefix > wordStarts)
    #expect(wordStarts > midWord)
}

@Test func optimalAlignmentChoosesWordStartOverEarlierMidWordLetter() throws {
    // In "Visual Studio Code", matching V(0), S(7), C(14) should beat "Visual x Code"
    // where 's' can only match mid-word inside "Visual".
    let withWordStartS = try #require(
        FuzzyMatcher.score(query: "vsc", candidate: "Visual Studio Code")
    )
    let onlyMidWordS = try #require(FuzzyMatcher.score(query: "vsc", candidate: "Visual x Code"))

    #expect(withWordStartS > onlyMidWordS)
}

@Test func camelCaseAndSeparatorWordStartsOutscoreMidWord() throws {
    let camelCase = try #require(FuzzyMatcher.score(query: "te", candidate: "TextEdit"))
    let separator = try #require(FuzzyMatcher.score(query: "te", candidate: "Top-Editor"))
    let midWord = try #require(FuzzyMatcher.score(query: "te", candidate: "Tame"))

    #expect(camelCase > midWord)
    #expect(separator > midWord)
}

@Test func equalPrefixMatchesTieExactly() throws {
    let calculator = try #require(FuzzyMatcher.score(query: "cal", candidate: "Calculator"))
    let calendar = try #require(FuzzyMatcher.score(query: "cal", candidate: "Calendar"))

    #expect(calculator == calendar)
}
