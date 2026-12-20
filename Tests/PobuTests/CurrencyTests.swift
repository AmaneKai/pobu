import AppKit
import Testing

@testable import PobuCore

private let response = Data(
    """
    [{"date":"2026-01-15","base":"EUR","quote":"USD","rate":2},
     {"date":"2026-01-15","base":"EUR","quote":"PHP","rate":100}]
    """.utf8)

private func temporaryFile() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("pobu-rates-\(UUID().uuidString)/rates.json")
}

@Test func parsesAmountsAndLeavesWeightsAlone() {
    typealias P = CurrencyParser.Parsed
    #expect(CurrencyParser.parse("100 usd to php") == P(amount: 100, from: "USD", to: "PHP"))
    #expect(CurrencyParser.parse("300 krone in euros") == P(amount: 300, from: "NOK", to: "EUR"))
    #expect(CurrencyParser.parse("100 twd -> usd") == P(amount: 100, from: "TWD", to: "USD"))
    #expect(CurrencyParser.parse("$1,000") == P(amount: 1000, from: "USD", to: nil))
    #expect(CurrencyParser.parse("5 pounds to usd") == P(amount: 5, from: "GBP", to: "USD"))
    #expect(CurrencyParser.parse("£5") == P(amount: 5, from: "GBP", to: nil))
    for other in ["5 pounds", "5 pounds to kg", "32 ft to m", "100", "100 usd to", "safari"] {
        #expect(CurrencyParser.parse(other) == nil, "\(other)")
    }
}

@Test func fetchesSavesAndSurvivesBadResponses() async throws {
    let file = temporaryFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }

    let store = RateStore(fileURL: file, fetch: { response })
    #expect(store.snapshot == nil)
    await store.refreshIfStale()
    #expect(store.snapshot?.rates == ["EUR": 1, "USD": 2, "PHP": 100])

    // A later, broken response leaves the saved rates in place.
    let later = RateStore(
        fileURL: file, fetch: { Data("oops".utf8) },
        now: { Date().addingTimeInterval(3 * 86_400) })
    await later.refreshIfStale()
    #expect(later.snapshot?.rates["PHP"] == 100)

    try Data("not json".utf8).write(to: file)
    #expect(RateStore(fileURL: file, fetch: { response }).snapshot == nil)
}

@Test func convertsFromSavedRatesAndShowsTheirAge() async {
    let file = temporaryFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    let store = RateStore(fileURL: file, fetch: { response })
    #expect(CurrencyProvider(store: store).answer(for: "$100") == nil)
    await store.refreshIfStale()

    let provider = CurrencyProvider(store: store, homeCurrency: "PHP")
    let result = provider.answer(for: "$100")?.first
    #expect(result?.title == "5000.00 PHP")
    #expect(result?.card?.answerCaption == "Philippine Peso")
    #expect(provider.answer(for: "100 php")?.first?.title == "2.00 USD")

    let old = CurrencyProvider(
        store: store, homeCurrency: "PHP", now: { Date().addingTimeInterval(3.5 * 86_400) })
    #expect(old.answer(for: "$1")?.first?.card?.answerCaption == "Philippine Peso · 3 days old")
}

@Test func sharedWordsFollowTheMacsCurrency() {
    func from(_ input: String, _ home: String) -> String? {
        CurrencyParser.parse(input, homeCurrency: home)?.from
    }
    #expect(from("100 pesos", "PHP") == "PHP")
    #expect(from("100 pesos", "JPY") == "MXN")
    #expect(from("$5", "TWD") == "TWD")
    #expect(from("5 dollars", "EUR") == "USD")
    #expect(from("5 krone", "DKK") == "DKK")
    #expect(from("5 php", "MXN") == "PHP")
}

@Test func yenHasNoDecimals() async {
    let file = temporaryFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    let data = Data(#"[{"base":"EUR","quote":"JPY","rate":160.4}]"#.utf8)
    let store = RateStore(fileURL: file, fetch: { data })
    await store.refreshIfStale()

    #expect(CurrencyProvider(store: store).answer(for: "10 eur to yen")?.first?.title == "1604 JPY")
}
