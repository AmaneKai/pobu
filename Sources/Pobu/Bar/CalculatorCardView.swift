import AppKit

/// Shows a calculation as two halves: the expression on the left and the answer on the right.
@MainActor
final class CalculatorCardView: ResultItemView {
    static let height: CGFloat = 154

    private let background = HighlightPillView()
    private let inputLabel = CalculatorCardView.valueLabel()
    private let answerLabel = CalculatorCardView.valueLabel()
    private let inputBadge = BadgeView()
    private let answerBadge = BadgeView()
    private let sectionLabel = NSTextField(labelWithString: "Calculator")

    override var isSelected: Bool {
        didSet { background.isSelected = isSelected }
    }

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        background.idleAlpha = 0.05

        let section = sectionLabel
        section.font = .systemFont(ofSize: 12, weight: .semibold)
        section.textColor = .secondaryLabelColor

        let left = Self.column(inputLabel, inputBadge)
        let right = Self.column(answerLabel, answerBadge)
        let arrow = NSTextField(labelWithString: "→")
        arrow.font = .systemFont(ofSize: 15, weight: .medium)
        let topLine = Self.line()
        let bottomLine = Self.line()

        for view in [section, background] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        for view in [left, right, arrow, topLine, bottomLine] {
            view.translatesAutoresizingMaskIntoConstraints = false
            background.addSubview(view)
        }

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: Self.height),
            section.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            section.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),

            background.topAnchor.constraint(equalTo: topAnchor, constant: 28),
            background.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            background.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            background.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),

            arrow.centerXAnchor.constraint(equalTo: background.centerXAnchor),
            arrow.centerYAnchor.constraint(equalTo: background.centerYAnchor),
            topLine.centerXAnchor.constraint(equalTo: background.centerXAnchor),
            topLine.topAnchor.constraint(equalTo: background.topAnchor),
            topLine.bottomAnchor.constraint(equalTo: arrow.topAnchor, constant: -10),
            bottomLine.centerXAnchor.constraint(equalTo: background.centerXAnchor),
            bottomLine.topAnchor.constraint(equalTo: arrow.bottomAnchor, constant: 10),
            bottomLine.bottomAnchor.constraint(equalTo: background.bottomAnchor),

            left.centerYAnchor.constraint(equalTo: background.centerYAnchor),
            left.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 12),
            left.trailingAnchor.constraint(equalTo: background.centerXAnchor, constant: -24),
            right.centerYAnchor.constraint(equalTo: background.centerYAnchor),
            right.leadingAnchor.constraint(equalTo: background.centerXAnchor, constant: 24),
            right.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -12),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(answer: String, card: SearchResult.Card) {
        sectionLabel.stringValue = card.label
        inputLabel.attributedStringValue =
            card.label == "Calculator"
            ? Self.dimmingOperators(card.input) : Self.styled(card.input)
        answerLabel.attributedStringValue = Self.styled(answer)
        inputBadge.text = card.inputCaption
        answerBadge.text = card.answerCaption
    }

    private static func valueLabel() -> NSTextField {
        let label = NSTextField(labelWithString: "")
        label.lineBreakMode = .byTruncatingMiddle
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }

    private static func column(_ value: NSTextField, _ badge: NSView) -> NSView {
        let stack = NSStackView(views: [value, badge])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 14
        return stack
    }

    private static func line() -> NSView {
        let line = NSBox()
        line.boxType = .separator
        line.widthAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }

    private static func styled(_ text: String) -> NSMutableAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byTruncatingMiddle
        return NSMutableAttributedString(
            string: text,
            attributes: [
                .font: NSFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: paragraph,
            ])
    }

    private static func dimmingOperators(_ text: String) -> NSAttributedString {
        let result = styled(text)
        for index in text.indices where "+-*/^%×".contains(text[index]) {
            result.addAttribute(
                .foregroundColor, value: NSColor.tertiaryLabelColor,
                range: NSRange(index...index, in: text))
        }
        return result
    }
}

/// A short label in a rounded box.
private final class BadgeView: NSView {
    override var wantsUpdateLayer: Bool { true }

    private let label = NSTextField(labelWithString: "")

    var text: String {
        get { label.stringValue }
        set { label.stringValue = newValue }
    }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 6

        label.font = .systemFont(ofSize: 12, weight: .semibold)
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 3),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateLayer() {
        layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor
    }
}
