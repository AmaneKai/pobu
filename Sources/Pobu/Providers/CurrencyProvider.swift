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
        let text = Self.amount(converted, target)
        let days = Int(now().timeIntervalSince(snapshot.fetchedAt) / 86_400)
        let age = days >= 2 ? " · \(days) days old" : ""
        let copy = self.copy
        var listed: Set<String> = [parsed.from, target]
        let more = [homeCurrency, "USD", "EUR", "GBP", "JPY", "PHP"].compactMap {
            code -> SearchResult? in
            guard listed.insert(code).inserted, let rate = snapshot.rates[code] else { return nil }
            return .conversion(
                Self.amount(parsed.amount / fromRate * rate, code), name: Self.name(code),
                symbol: "dollarsign", copy: copy)
        }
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
                more: more,
                action: { copy(text) }
            )
        ]
    }

    /// Yen and won are written without decimals.
    private static func amount(_ value: Double, _ code: String) -> String {
        let decimals = ["JPY", "KRW"].contains(code) ? 0 : 2
        return "\(String(format: "%.*f", decimals, value)) \(code)"
    }

    private static func name(_ code: String) -> String {
        Locale(identifier: "en_US").localizedString(forCurrencyCode: code) ?? code
    }
}
