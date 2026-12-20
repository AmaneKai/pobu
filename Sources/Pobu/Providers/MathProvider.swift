import AppKit

/// Shows the answer to an arithmetic expression as a result. Enter copies the answer.
struct MathProvider: AnswerProvider {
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
        guard let evaluation = MathParser.evaluate(query), !evaluation.isLiteral else {
            return nil
        }
        let text = MathParser.format(evaluation.value)
        let copy = self.copy
        return [
            SearchResult(
                id: "math",
                title: text,
                icon: .symbol("equal"),
                copyText: text,
                card: SearchResult.Card(
                    input: query.trimmingCharacters(in: .whitespaces),
                    inputCaption: MathCaptions.operation(query),
                    answerCaption: MathCaptions.words(evaluation.value) ?? "Result"
                ),
                action: { copy(text) }
            )
        ]
    }
}
