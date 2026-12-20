import AppKit

/// Displays the vertical list of search results beneath the search input row.
@MainActor
final class ResultListView: NSView {
    static let rowHeight: CGFloat = 44
    static let verticalPadding: CGFloat = 6
    static let dividerHeight: CGFloat = 1
    static let headingHeight: CGFloat = 24

    /// Invoked with the row index when the user clicks a result row.
    var onSelect: ((Int) -> Void)?
    /// Invoked with how many rows to move, down being positive.
    var onScroll: ((Int) -> Void)?
    private var scrolled: CGFloat = 0

    /// The currently highlighted row index, or `nil` when there are no results.
    private(set) var selectedIndex: Int?

    /// Total height required to display the current results, or `0` when empty.
    var preferredHeight: CGFloat {
        guard !rowViews.isEmpty else { return 0 }
        return Self.dividerHeight
            + Self.verticalPadding * 2
            + rowViews.map(\.height).reduce(0, +)
            + CGFloat(headings.count) * Self.headingHeight
    }

    private let divider = DividerView()
    private let stackView = NSStackView()
    private var rowViews: [ResultItemView] = []
    private var rowPool: [ResultRowView] = []
    private lazy var card = makeCard()
    private var headings: [SectionHeading] = []
    private var activeConstraints: [NSLayoutConstraint] = []

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        translatesAutoresizingMaskIntoConstraints = false
        isHidden = true

        divider.translatesAutoresizingMaskIntoConstraints = false
        addSubview(divider)

        stackView.orientation = .vertical
        stackView.alignment = .leading
        stackView.distribution = .fill
        stackView.spacing = 0
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)
        for _ in 0..<8 { _ = makeRow() }

        activeConstraints = [
            divider.topAnchor.constraint(equalTo: topAnchor),
            divider.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            divider.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            divider.heightAnchor.constraint(equalToConstant: Self.dividerHeight),

            stackView.topAnchor.constraint(
                equalTo: divider.bottomAnchor,
                constant: Self.verticalPadding
            ),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.bottomAnchor.constraint(
                equalTo: bottomAnchor,
                constant: -Self.verticalPadding
            ),
        ]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Replaces the displayed rows and updates the selection highlight.
    /// `position` says which part of a longer list this is.
    func update(results: [SearchResult], selectedIndex: Int?, position: String? = nil) {
        for view in rowViews {
            stackView.removeArrangedSubview(view)
            view.isHidden = true
        }
        rowViews.removeAll()
        for heading in headings {
            heading.removeFromSuperview()
        }
        headings.removeAll()

        guard !results.isEmpty else {
            self.selectedIndex = nil
            NSLayoutConstraint.deactivate(activeConstraints)
            isHidden = true
            return
        }

        var spareRows = rowPool[...]
        for (index, result) in results.enumerated() {
            let row: ResultItemView
            if let card = result.card {
                self.card.configure(answer: result.title, card: card)
                row = self.card
            } else {
                let reused = spareRows.popFirst() ?? makeRow()
                reused.configure(result)
                row = reused
            }
            row.onClick = { [weak self] in
                self?.onSelect?(index)
            }
            if let section = result.section, index == 0 || results[index - 1].section != section {
                let title = position.map { "\(section)  ·  \($0)" } ?? section
                let heading = SectionHeading(title)
                stackView.addArrangedSubview(heading)
                heading.widthAnchor.constraint(equalTo: stackView.widthAnchor).isActive = true
                headings.append(heading)
            }
            row.isHidden = false
            stackView.addArrangedSubview(row)
            rowViews.append(row)
        }
        isHidden = false
        NSLayoutConstraint.activate(activeConstraints)
        setSelectedIndex(selectedIndex)
    }

    override func scrollWheel(with event: NSEvent) {
        // A trackpad reports points, a mouse wheel reports notches.
        let perRow = event.hasPreciseScrollingDeltas ? Self.rowHeight / 2 : 1
        scrolled -= event.scrollingDeltaY
        let rows = Int(scrolled / perRow)
        guard rows != 0 else { return }
        scrolled -= CGFloat(rows) * perRow
        onScroll?(rows)
    }

    /// Rows are kept and refilled, because building views on every keystroke is too slow.
    private func makeRow() -> ResultRowView {
        let row = ResultRowView()
        add(row)
        rowPool.append(row)
        return row
    }

    private func makeCard() -> CalculatorCardView {
        let card = CalculatorCardView()
        add(card)
        return card
    }

    private func add(_ row: ResultItemView) {
        stackView.addSubview(row)
        row.widthAnchor.constraint(equalTo: stackView.widthAnchor).isActive = true
    }

    /// Updates only the selection highlight without rebuilding row views.
    func setSelectedIndex(_ index: Int?) {
        let validIndex = index.flatMap { rowViews.indices.contains($0) ? $0 : nil }
        selectedIndex = validIndex
        for (i, row) in rowViews.enumerated() {
            row.isSelected = (i == validIndex)
        }
    }
}

@MainActor
private final class DividerView: NSView {
    override var wantsUpdateLayer: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateLayer() {
        layer?.backgroundColor = NSColor.separatorColor.cgColor
    }
}

/// The base class for anything that can be selected in the result list.
@MainActor
class ResultItemView: NSView {
    var onClick: (() -> Void)?
    var isSelected = false
    var height: CGFloat {
        self is CalculatorCardView ? CalculatorCardView.height : ResultListView.rowHeight
    }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }
}

@MainActor
private final class ResultRowView: ResultItemView {
    override var isSelected: Bool {
        didSet {
            updateAppearance()
        }
    }

    private let highlightView = HighlightPillView()
    private let iconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let kindLabel = NSTextField(labelWithString: "")
    private var isSymbolIcon = false

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        setupViews()
    }

    func configure(_ result: SearchResult) {
        titleLabel.stringValue = result.title
        subtitleLabel.stringValue = result.subtitle ?? ""
        subtitleLabel.isHidden = result.subtitle == nil
        kindLabel.stringValue = result.kind ?? ""

        switch result.icon {
        case .file(let url):
            isSymbolIcon = false
            iconView.contentTintColor = nil
            iconView.image = IconCache.shared.image(for: url)
        case .symbol(let name):
            isSymbolIcon = true
            iconView.image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
            iconView.symbolConfiguration = .init(pointSize: 18, weight: .medium)
        }
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        highlightView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(highlightView)

        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = .systemFont(ofSize: 15, weight: .regular)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.maximumNumberOfLines = 1
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.lineBreakMode = .byTruncatingMiddle
        subtitleLabel.maximumNumberOfLines = 1
        subtitleLabel.setContentCompressionResistancePriority(
            .init(NSLayoutConstraint.Priority.defaultLow.rawValue - 1), for: .horizontal)
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)
        subtitleLabel.setContentHuggingPriority(.required, for: .horizontal)
        kindLabel.font = .systemFont(ofSize: 13, weight: .regular)

        // Takes up the free space, so the kind sits at the right edge.
        let spacer = NSView()
        spacer.setContentHuggingPriority(.init(1), for: .horizontal)

        let rowStack = NSStackView(views: [
            iconView, titleLabel, subtitleLabel, spacer, kindLabel,
        ])
        rowStack.orientation = .horizontal
        rowStack.alignment = .centerY
        rowStack.distribution = .fill
        rowStack.spacing = 12
        rowStack.edgeInsets = NSEdgeInsets(top: 0, left: 10, bottom: 0, right: 12)
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        highlightView.addSubview(rowStack)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: ResultListView.rowHeight),

            highlightView.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            highlightView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            highlightView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            highlightView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),

            iconView.widthAnchor.constraint(equalToConstant: 28),
            iconView.heightAnchor.constraint(equalToConstant: 28),

            rowStack.topAnchor.constraint(equalTo: highlightView.topAnchor),
            rowStack.bottomAnchor.constraint(equalTo: highlightView.bottomAnchor),
            rowStack.leadingAnchor.constraint(equalTo: highlightView.leadingAnchor),
            rowStack.trailingAnchor.constraint(equalTo: highlightView.trailingAnchor),
        ])
    }

    private func updateAppearance() {
        highlightView.isSelected = isSelected
        titleLabel.textColor = isSelected ? .alternateSelectedControlTextColor : .labelColor
        subtitleLabel.textColor =
            isSelected
            ? .alternateSelectedControlTextColor.withAlphaComponent(0.8)
            : .secondaryLabelColor
        kindLabel.textColor = subtitleLabel.textColor
        if isSymbolIcon {
            iconView.contentTintColor =
                isSelected ? .alternateSelectedControlTextColor : .secondaryLabelColor
        }
    }
}

/// The small title above a group of rows.
private final class SectionHeading: NSView {
    init(_ title: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 12, weight: .semibold)
        label.textColor = .secondaryLabelColor
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: ResultListView.headingHeight),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -18),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

@MainActor
final class HighlightPillView: NSView {
    /// Background strength when not selected.
    var idleAlpha: CGFloat = 0

    override var wantsUpdateLayer: Bool { true }

    var isSelected: Bool = false {
        didSet {
            needsDisplay = true
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.cornerCurve = .continuous
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateLayer() {
        layer?.backgroundColor =
            isSelected && idleAlpha == 0
            ? NSColor.selectedContentBackgroundColor.cgColor
            : NSColor.labelColor.withAlphaComponent(isSelected ? idleAlpha * 2 : idleAlpha).cgColor
    }
}
