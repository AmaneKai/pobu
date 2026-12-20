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
                action: { copy(text) }
            )
        ]
    }
}
