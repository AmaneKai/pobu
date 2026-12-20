import AppKit

/// Converts money with the saved rates. It never uses the network. Enter copies the result.
struct CurrencyProvider: AnswerProvider {
    private let store: RateStore
    private let homeCurrency: String
    private let defaultTarget: String
    private let now: @Sendable () -> Date
    private let copy: @MainActor @Sendable (String) -> Void

    init(
        store: RateStore = .shared,
        homeCurrency: String = Locale.current.currency?.identifier ?? "USD",
        defaultTarget: String? = nil,
        now: @escaping @Sendable () -> Date = { Date() },
        copy: @escaping @MainActor @Sendable (String) -> Void = { text in
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        }
    ) {
        self.store = store
        self.homeCurrency = homeCurrency
        self.defaultTarget = defaultTarget ?? homeCurrency
        self.now = now
        self.copy = copy
    }

    func answer(for query: String) -> [SearchResult]? {
        guard let parsed = CurrencyParser.parse(query, homeCurrency: homeCurrency),
            let snapshot = store.snapshot
        else {
            return nil
        }
        let target = parsed.to ?? (parsed.from == defaultTarget ? "USD" : defaultTarget)
        // A bare amount already in the only default has nothing to convert to.
        guard parsed.to != nil || target != parsed.from,
            let fromRate = snapshot.rates[parsed.from], let toRate = snapshot.rates[target]
        else { return nil }

        let converted = parsed.amount / fromRate * toRate
        // Yen and won are written without decimals.
        let decimals = ["JPY", "KRW"].contains(target) ? 0 : 2
        let text = "\(String(format: "%.*f", decimals, converted)) \(target)"
        let days = Int(now().timeIntervalSince(snapshot.fetchedAt) / 86_400)
        let age = days >= 2 ? " · \(days) days old" : ""
        let copy = self.copy
        return [
            SearchResult(
                id: "currency",
                title: text,
                icon: .symbol("dollarsign"),
                copyText: text,
                card: SearchResult.Card(
                    label: "Currency",
                    input: "\(MathParser.format(parsed.amount)) \(parsed.from)",
                    inputCaption: Self.name(parsed.from),
                    answerCaption: Self.name(target) + age
                ),
                action: { copy(text) }
            )
        ]
    }

    private static func name(_ code: String) -> String {
        Locale(identifier: "en_US").localizedString(forCurrencyCode: code) ?? code
    }
}
