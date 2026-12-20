import AppKit

/// Builds the views shown inside the bar.
@MainActor
enum BarViews {
    static let barSize = NSSize(width: 620, height: 56)
    private static let cornerRadius: CGFloat = 16

    static func searchField() -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 22, weight: .regular)
        field.placeholderString = "Search"
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        return field
    }

    /// Lays out the magnifying glass and the search field side by side.
    static func inputRow(searchField: NSTextField) -> NSView {
        let icon = searchIcon()
        let stack = NSStackView(views: [icon, searchField])
        stack.distribution = .fill
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 18, bottom: 0, right: 18)
        stack.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 22),
            icon.heightAnchor.constraint(equalToConstant: 22),
        ])
        return stack
    }

    /// Stacks the fixed-height input row above the dynamically sized result list.
    static func container(inputRow: NSView, resultList: ResultListView) -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(inputRow)
        container.addSubview(resultList)

        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: barSize.width),

            inputRow.topAnchor.constraint(equalTo: container.topAnchor),
            inputRow.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            inputRow.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            inputRow.heightAnchor.constraint(equalToConstant: barSize.height),

            resultList.topAnchor.constraint(equalTo: inputRow.bottomAnchor),
            resultList.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            resultList.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            resultList.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        return container
    }

    static func backdrop(wrapping content: NSView) -> NSView {
        #if compiler(>=6.2)
            if #available(macOS 26, *) {
                let glass = NSGlassEffectView()
                glass.cornerRadius = cornerRadius
                glass.contentView = content
                return rounded(glass)
            }
        #endif

        let effect = NSVisualEffectView()
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = cornerRadius
        effect.layer?.cornerCurve = .continuous
        effect.layer?.masksToBounds = true

        effect.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: effect.topAnchor),
            content.bottomAnchor.constraint(equalTo: effect.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: effect.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: effect.trailingAnchor),
        ])
        return effect
    }

    /// Clips to the rounded shape, so the window has no square corners for its shadow to trace.
    private static func rounded(_ view: NSView) -> NSView {
        let clip = NSView()
        clip.wantsLayer = true
        clip.layer?.cornerRadius = cornerRadius
        clip.layer?.cornerCurve = .continuous
        clip.layer?.masksToBounds = true

        view.translatesAutoresizingMaskIntoConstraints = false
        clip.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: clip.topAnchor),
            view.bottomAnchor.constraint(equalTo: clip.bottomAnchor),
            view.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: clip.trailingAnchor),
        ])
        return clip
    }

    private static func searchIcon() -> NSImageView {
        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)
        icon.symbolConfiguration = .init(pointSize: 18, weight: .medium)
        icon.contentTintColor = .secondaryLabelColor
        return icon
    }
}
