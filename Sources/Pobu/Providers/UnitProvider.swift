import AppKit

/// Shows a unit conversion as a card. Enter copies the result.
struct UnitProvider: AnswerProvider {
    private let copy: @MainActor @Sendable (String) -> Void

    init(
        copy: @escaping @MainActor @Sendable (String) -> Void = { text in
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        }
    ) {
        self.copy = copy
    }

    func answer(for query: String) -> [SearchResult]? {
        guard let parsed = UnitParser.parse(query) else { return nil }
        let converted = UnitParser.convert(parsed.value, from: parsed.from, to: parsed.to)
        guard converted.isFinite else { return nil }

        let text = "\(UnitParser.formatResult(converted)) \(parsed.to.symbol)"
        let copy = self.copy
        let others = MeasureUnit.allCases.filter {
            $0.kind == parsed.from.kind && $0 != parsed.from && $0 != parsed.to
        }
        let more = others.compactMap { unit -> SearchResult? in
            let value = UnitParser.convert(parsed.value, from: parsed.from, to: unit)
            let number = UnitParser.formatResult(value)
            // Too small to show in two decimals.
            guard value.isFinite, number != "0" || value == 0 else { return nil }
            return .conversion(
                "\(number) \(unit.symbol)", name: unit.label, symbol: "ruler", copy: copy)
        }
        return [
            SearchResult(
                id: "units",
                title: text,
                icon: .symbol("ruler"),
                copyText: text,
                card: SearchResult.Card(
                    label: "Units",
                    input: "\(MathParser.format(parsed.value)) \(parsed.from.symbol)",
                    inputCaption: parsed.from.label,
                    answerCaption: parsed.to.label
                ),
                more: more,
                action: { copy(text) }
            )
        ]
    }
}
