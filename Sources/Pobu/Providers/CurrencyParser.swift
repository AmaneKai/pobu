import Foundation

/// Reads input like `100 usd to php`, `$100` or `300 krone in euros`.
enum CurrencyParser {
    struct Parsed: Equatable {
        let amount: Double
        /// ISO 4217 code, such as `USD`.
        let from: String
        /// `nil` when the input has no target.
        let to: String?
    }

    private static let symbols: [Character: String] = [
        "€": "EUR", "£": "GBP", "¥": "JPY",
    ]

    /// Words that several currencies share. The Mac's currency wins if it is one of them.
    private static let shared: [String: (codes: Set<String>, fallback: String)] = {
        let dollar: (Set<String>, String) = (
            ["USD", "AUD", "CAD", "NZD", "HKD", "SGD", "TWD"], "USD"
        )
        let peso: (Set<String>, String) = (
            ["MXN", "PHP", "ARS", "CLP", "COP", "CUP", "DOP", "UYU"], "MXN"
        )
        let krone: (Set<String>, String) = (["NOK", "DKK"], "NOK")
        return [
            "$": dollar, "dollar": dollar, "dollars": dollar, "peso": peso, "pesos": peso,
            "krone": krone, "kroner": krone,
        ]
    }()

    private static let names: [String: String] = [
        "euro": "EUR", "euros": "EUR", "yen": "JPY", "krona": "SEK",
        "kronor": "SEK", "franc": "CHF", "francs": "CHF", "yuan": "CNY", "won": "KRW",
        "rupee": "INR", "rupees": "INR", "baht": "THB",
    ]

    private static let codes = Set(Locale.commonISOCurrencyCodes)

    static func parse(_ input: String, homeCurrency: String = "USD") -> Parsed? {
        var text =
            input
            .lowercased()
            .replacingOccurrences(of: "->", with: " to ")
            .replacingOccurrences(of: "→", with: " to ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        var symbolCode: String?
        if let first = text.first,
            let code = symbols[first] ?? code(String(first), homeCurrency)
        {
            symbolCode = code
            text = String(text.dropFirst()).trimmingCharacters(in: .whitespaces)
        }

        let digits = text.prefix { ($0.isASCII && $0.isNumber) || $0 == "." || $0 == "," }
        guard let amount = Double(digits.filter { $0 != "," }), amount.isFinite else { return nil }
        var words = text.dropFirst(digits.count).split(whereSeparator: \.isWhitespace)
            .map(String.init)

        let from: String
        let fromIsPound: Bool
        if let symbolCode {
            from = symbolCode
            fromIsPound = false
        } else {
            guard !words.isEmpty else { return nil }
            let word = words.removeFirst()
            fromIsPound = isPound(word)
            guard let code = fromIsPound ? "GBP" : code(word, homeCurrency) else { return nil }
            from = code
        }

        // "5 pounds" alone is a weight.
        if words.isEmpty {
            return fromIsPound ? nil : Parsed(amount: amount, from: from, to: nil)
        }

        guard words.count == 2, words[0] == "to" || words[0] == "in" else { return nil }
        let toIsPound = isPound(words[1])
        guard !(fromIsPound && toIsPound), let to = toIsPound ? "GBP" : code(words[1], homeCurrency)
        else {
            return nil
        }
        return Parsed(amount: amount, from: from, to: to)
    }

    private static func isPound(_ word: String) -> Bool {
        word == "pound" || word == "pounds"
    }

    private static func code(_ word: String, _ home: String) -> String? {
        if let group = shared[word] {
            return group.codes.contains(home) ? home : group.fallback
        }
        if let code = names[word] { return code }
        let upper = word.uppercased()
        return codes.contains(upper) ? upper : nil
    }
}
