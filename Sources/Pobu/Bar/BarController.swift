import AppKit

@MainActor
final class BarController: NSObject, NSWindowDelegate, NSTextFieldDelegate {
    private let maxResults: Int
    private let providers: [any AnswerProvider]
    private let pasteboard: NSPasteboard
    private var appWatcher: DirectoryWatcher?
    private let panel: BarPanel
    private let searchField: NSTextField
    private let resultList: ResultListView

    private(set) var results: [SearchResult] = []
    private(set) var selectedIndex: Int?

    var panelFrame: NSRect { panel.frame }
    var isVisible: Bool { panel.isVisible }

    convenience init(settings: Settings) {
        let apps = AppProvider(usage: UsageStore(), showRecent: settings.showRecent)
        self.init(
            providers: [
                MathProvider(), UnitProvider(), TimeProvider(),
                CurrencyProvider(defaultTarget: settings.defaultCurrency), apps,
            ],
            maxResults: settings.maxResults)
        watch(apps)
    }

    /// Rescans when apps are installed or removed.
    private func watch(_ apps: AppProvider) {
        appWatcher = DirectoryWatcher(directories: AppProvider.defaultDirectories) {
            apps.rescan()
            Task { @MainActor in IconCache.shared.warmUp(apps.iconURLs) }
        }
    }

    init(
        providers: [any AnswerProvider],
        pasteboard: NSPasteboard = .general,
        maxResults: Int = 8
    ) {
        self.maxResults = maxResults
        let rect = NSRect(origin: .zero, size: BarViews.barSize)
        self.providers = providers
        self.pasteboard = pasteboard
        self.panel = BarPanel(contentRect: rect)
        self.searchField = BarViews.searchField()
        self.resultList = ResultListView()

        super.init()

        let content = BarViews.container(
            inputRow: BarViews.inputRow(searchField: searchField),
            resultList: resultList
        )
        panel.contentView = BarViews.backdrop(wrapping: content)
        panel.delegate = self
        panel.onEscape = { [weak self] in self?.hide() }
        panel.onCopy = { [weak self] in self?.copySelected() ?? false }
        panel.onNumber = { [weak self] number in self?.activate(number: number) ?? false }
        searchField.delegate = self
        resultList.onSelect = { [weak self] index in self?.activate(at: index) }
        IconCache.shared.warmUp(providers.flatMap(\.iconURLs))
        prewarm()
    }

    /// Lays out the bar once with results, so the first real use does not pay for it.
    private func prewarm() {
        for query in ["a", "1+1", ""] {
            updateQuery(query)
            panel.layoutIfNeeded()
            panel.displayIfNeeded()
        }

        // The first time a window goes on screen is slow, so do that once while invisible.
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.displayIfNeeded()
        CATransaction.flush()
        panel.orderOut(nil)
        panel.alphaValue = 1
    }

    func toggle() {
        if panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        updateQuery(searchField.stringValue)
        positionPanel()
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(searchField)
        panel.invalidateShadow()
    }

    func hide() {
        panel.orderOut(nil)
        searchField.stringValue = ""
        updateQuery("")
    }

    func updateQuery(_ query: String) {
        let matched =
            providers
            .compactMap { $0.answer(for: query) }
            .flatMap { $0 }
            .prefix(maxResults)

        results = Array(matched)
        selectedIndex = results.isEmpty ? nil : 0
        resultList.update(results: results, selectedIndex: selectedIndex)
        resizePanelToFit()
    }

    func moveSelection(delta: Int) {
        guard !results.isEmpty else { return }
        let current = selectedIndex ?? 0
        let next = min(max(current + delta, 0), results.count - 1)
        selectedIndex = next
        resultList.setSelectedIndex(next)
    }

    func activateSelected() {
        guard let index = selectedIndex else { return }
        activate(at: index)
    }

    /// Copies the selected result's answer. Returns false if it has nothing to copy.
    @discardableResult
    func copySelected() -> Bool {
        guard let index = selectedIndex, let text = results[index].copyText else { return false }
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        return true
    }

    /// Runs result 1 to 9. Returns false if there is no such result.
    @discardableResult
    func activate(number: Int) -> Bool {
        guard results.indices.contains(number - 1) else { return false }
        activate(at: number - 1)
        return true
    }

    func activate(at index: Int) {
        guard results.indices.contains(index) else { return }
        let action = results[index].action
        hide()
        action()
    }

    func windowDidResignKey(_ notification: Notification) {
        hide()
    }

    func controlTextDidChange(_ obj: Notification) {
        updateQuery(searchField.stringValue)
    }

    func control(
        _ control: NSControl,
        textView: NSTextView,
        doCommandBy commandSelector: Selector
    ) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.cancelOperation(_:)):
            hide()
            return true
        case #selector(NSResponder.moveUp(_:)):
            moveSelection(delta: -1)
            return true
        case #selector(NSResponder.moveDown(_:)):
            moveSelection(delta: 1)
            return true
        case #selector(NSResponder.insertNewline(_:)):
            activateSelected()
            return true
        default:
            return false
        }
    }

    private func resizePanelToFit() {
        var frame = panel.frame
        let topY = frame.maxY
        let newHeight = BarViews.barSize.height + resultList.preferredHeight
        guard frame.size.height != newHeight else { return }

        frame.size.height = newHeight
        frame.origin.y = topY - newHeight
        panel.setFrame(frame, display: true)
        panel.invalidateShadow()
    }

    private func positionPanel() {
        let mouse = NSEvent.mouseLocation
        let screen =
            NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }

        let size = panel.frame.size
        let x = visible.midX - size.width / 2
        let y = visible.maxY - visible.height * 0.22 - size.height
        panel.setFrameOrigin(NSPoint(x: round(x), y: round(y)))
    }
}
