import AppKit

/// Displays the vertical list of search results beneath the search input row.
@MainActor
final class ResultListView: NSView {
    static let rowHeight: CGFloat = 44
    static let verticalPadding: CGFloat = 6
    static let dividerHeight: CGFloat = 1

    /// Invoked with the row index when the user clicks a result row.
    var onSelect: ((Int) -> Void)?

    /// The currently highlighted row index, or `nil` when there are no results.
    private(set) var selectedIndex: Int?

    /// Total height required to display the current results, or `0` when empty.
    var preferredHeight: CGFloat {
        guard !rowViews.isEmpty else { return 0 }
        return Self.dividerHeight
            + Self.verticalPadding * 2
            + CGFloat(rowViews.count) * Self.rowHeight
    }

    private let divider = DividerView()
    private let stackView = NSStackView()
    private var rowViews: [ResultRowView] = []
    private var activeConstraints: [NSLayoutConstraint] = []

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        translatesAutoresizingMaskIntoConstraints = false
        isHidden = true

        divider.translatesAutoresizingMaskIntoConstraints = false
        addSubview(divider)

        stackView.orientation = .vertical
        stackView.alignment = .leading
        stackView.distribution = .fillEqually
        stackView.spacing = 0
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)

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
    func update(results: [SearchResult], selectedIndex: Int?) {
        for view in rowViews {
            stackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        rowViews.removeAll()

        guard !results.isEmpty else {
            self.selectedIndex = nil
            NSLayoutConstraint.deactivate(activeConstraints)
            isHidden = true
            return
        }

        for (index, result) in results.enumerated() {
            let row = ResultRowView(result: result)
            row.onClick = { [weak self] in
                self?.onSelect?(index)
            }
            stackView.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stackView.widthAnchor).isActive = true
            rowViews.append(row)
        }

        isHidden = false
        NSLayoutConstraint.activate(activeConstraints)
        setSelectedIndex(selectedIndex)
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

@MainActor
private final class ResultRowView: NSView {
    var onClick: (() -> Void)?

    var isSelected: Bool = false {
        didSet {
            updateAppearance()
        }
    }

    private let highlightView = HighlightPillView()
    private let iconView = NSImageView()
    private let titleLabel: NSTextField
    private let subtitleLabel: NSTextField?
    private let isSymbolIcon: Bool

    init(result: SearchResult) {
        self.titleLabel = NSTextField(labelWithString: result.title)
        if let subtitle = result.subtitle {
            self.subtitleLabel = NSTextField(labelWithString: subtitle)
        } else {
            self.subtitleLabel = nil
        }

        switch result.icon {
        case .file(let url):
            self.isSymbolIcon = false
            iconView.image = IconCache.shared.image(for: url)
        case .symbol(let name):
            self.isSymbolIcon = true
            iconView.image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
            iconView.symbolConfiguration = .init(pointSize: 18, weight: .medium)
        }

        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        setupViews()
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        onClick?()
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

        var arrangedViews: [NSView] = [iconView, titleLabel]
        if let subtitleLabel {
            subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
            subtitleLabel.alignment = .right
            subtitleLabel.lineBreakMode = .byTruncatingTail
            subtitleLabel.maximumNumberOfLines = 1
            subtitleLabel.setContentHuggingPriority(.required, for: .horizontal)
            arrangedViews.append(subtitleLabel)
        }

        let rowStack = NSStackView(views: arrangedViews)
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
        subtitleLabel?.textColor =
            isSelected
            ? .alternateSelectedControlTextColor.withAlphaComponent(0.8)
            : .secondaryLabelColor
        if isSymbolIcon {
            iconView.contentTintColor =
                isSelected ? .alternateSelectedControlTextColor : .secondaryLabelColor
        }
    }
}

@MainActor
private final class HighlightPillView: NSView {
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
            isSelected ? NSColor.selectedContentBackgroundColor.cgColor : NSColor.clear.cgColor
    }
}
