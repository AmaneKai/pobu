import AppKit

@MainActor
final class BarController: NSObject, NSWindowDelegate, NSTextFieldDelegate {
    private var maxResults: Int
    private var providers: [any AnswerProvider]
    private var apps: AppProvider?
    private let pasteboard: NSPasteboard
    private var appWatcher: DirectoryWatcher?
    private var files: (any FileSearching)?
    private var foundFiles: [SearchResult] = []
    /// Counts queries, so a late reply for an older one is ignored.
    private var queryNumber = 0
    private var isPrewarming = false
    private let showsFallbacks: Bool
    private var fallbacks: [SearchResult] = []
    /// Set by “Search Files”, until the bar is hidden or the field emptied.
    private var onlyFiles = false
    /// Set by Tab, until the text changes.
    private var showsMore = false
    private var answers: [SearchResult] = []
    private let panel: BarPanel
    private let searchField: NSTextField
    private let resultList: ResultListView

    private(set) var results: [SearchResult] = []
    private(set) var selectedIndex: Int?
    /// The first result on screen. Only Search Files has more results than rows.
    private var firstVisible = 0

    var panelFrame: NSRect { panel.frame }
    var isVisible: Bool { panel.isVisible }

    /// The text in the search field. It stays when the bar is hidden.
    var query: String {
        get { searchField.stringValue }
        set {
            searchField.stringValue = newValue
            updateQuery(newValue)
        }
    }

    var selectedText: String {
        (searchField.currentEditor()?.selectedRange).map {
            (searchField.stringValue as NSString).substring(with: $0)
        } ?? ""
    }

    convenience init(settings: Settings) {
        let apps = AppProvider(usage: UsageStore(), showRecent: settings.showRecent)
        self.init(
            providers: [
                MathProvider(), UnitProvider(), TimeProvider(),
                CurrencyProvider(defaultTarget: settings.defaultCurrency), apps,
            ],
            maxResults: settings.maxResults,
            files: settings.files ? SpotlightFileSearch() : nil,
            showsFallbacks: true)
        self.apps = apps
        watch(apps)
    }

    /// Updates settings in place without rebuilding the panel or dropping the current query.
    func apply(settings: Settings) {
        maxResults = settings.maxResults
        if let apps {
            apps.setShowRecent(settings.showRecent)
            providers = [
                MathProvider(), UnitProvider(), TimeProvider(),
                CurrencyProvider(defaultTarget: settings.defaultCurrency), apps,
            ]
        }
        if settings.files {
            if files == nil {
                files = SpotlightFileSearch()
            }
        } else {
            files?.cancel()
            files = nil
            foundFiles = []
            onlyFiles = false
        }
        if panel.isVisible {
            updateQuery(searchField.stringValue)
        }
    }

    /// Called before quitting, so the last launch isn't lost.
    func saveUsage() {
        apps?.saveUsage()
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
        maxResults: Int = 8,
        files: (any FileSearching)? = nil,
        showsFallbacks: Bool = false
    ) {
        self.files = files
        self.showsFallbacks = showsFallbacks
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
        panel.onReveal = { [weak self] in self?.revealSelected() ?? false }
        searchField.delegate = self
        resultList.onSelect = { [weak self] row in
            guard let self else { return }
            self.activate(at: self.firstVisible + row)
        }
        resultList.onScroll = { [weak self] rows in self?.scroll(by: rows) }
        IconCache.shared.warmUp(providers.flatMap(\.iconURLs))
        prewarm()
    }

    /// Lays out the bar once with results, so the first real use does not pay for it.
    private func prewarm() {
        isPrewarming = true
        defer { isPrewarming = false }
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
        // Selected, so typing replaces it and one Backspace clears it.
        searchField.selectText(nil)
        panel.invalidateShadow()
    }

    func hide() {
        panel.orderOut(nil)
        onlyFiles = false
        showsMore = false
    }

    /// Shows or hides other conversions of the answer. Returns false if there are none.
    @discardableResult
    func toggleMore() -> Bool {
        guard answers.contains(where: { !$0.more.isEmpty }) else { return false }
        showsMore.toggle()
        showResults(selecting: nil)
        return true
    }

    func updateQuery(_ query: String) {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if typed.isEmpty { onlyFiles = false }
        showsMore = false
        answers =
            onlyFiles
            ? []
            : Array(
                providers
                    .compactMap { $0.answer(for: query) }
                    .flatMap { $0 }
                    .prefix(maxResults))
        fallbacks =
            showsFallbacks && !onlyFiles && !answers.contains(where: { $0.card != nil })
            ? Fallbacks.results(for: typed, includeFiles: files != nil) : []

        // A calculation or conversion is the answer, so files would only be noise.
        queryNumber += 1
        let number = queryNumber
        if let files, !isPrewarming, typed.count >= 2, !answers.contains(where: { $0.card != nil })
        {
            // Keep the files that still match, so the list doesn't jump on every key.
            // Content matches from a moment ago stay until new ones arrive. Name matches are
            // only kept while they still match.
            foundFiles =
                onlyFiles
                ? foundFiles.filter { $0.section == SearchResult.contentsSection }
                : foundFiles.filter { $0.title.localizedCaseInsensitiveContains(typed) }
            if onlyFiles && foundFiles.isEmpty {
                foundFiles = [Self.notice("Searching inside files…")]
            }
            files.search(typed, contents: onlyFiles) { [weak self] found in
                guard let self, number == self.queryNumber else { return }
                self.showFiles(found)
            }
        } else {
            files?.cancel()
            foundFiles = []
        }
        showResults(selecting: nil)
    }

    private func showFiles(_ found: [SearchResult]) {
        let selected = selectedIndex.flatMap { $0 > 0 ? results[$0].id : nil }
        foundFiles = onlyFiles && found.isEmpty ? [Self.notice("Nothing found")] : found
        showResults(selecting: selected)
    }

    /// A row that only says what is going on. Choosing it leaves the bar open.
    private static func notice(_ text: String) -> SearchResult {
        SearchResult(
            id: "notice",
            title: text,
            section: SearchResult.contentsSection,
            icon: .symbol("doc.text.magnifyingglass"),
            searchesFiles: true,
            action: {}
        )
    }

    /// Lists answers, then files. Files get at least 3 rows when there are that many.
    private func showResults(selecting id: String?) {
        // Fewer rows above the fallbacks, so the bar still fits on a small screen.
        let limit = fallbacks.isEmpty ? maxResults : min(maxResults, 6)
        let reserved = min(foundFiles.count, 3, limit - 1)
        let top = answers.prefix(limit - reserved)
        let shown = onlyFiles ? foundFiles : Array(foundFiles.prefix(limit - top.count))
        results = Array(top) + shown + fallbacks
        if showsMore, let answer = answers.first(where: { !$0.more.isEmpty }) {
            results = [answer] + answer.more.prefix(maxResults - 1)
        }
        selectedIndex = results.isEmpty ? nil : results.firstIndex { $0.id == id } ?? 0
        firstVisible = 0
        revealSelection()
        showRows()
    }

    private var visibleRows: Int {
        onlyFiles ? min(maxResults, results.count) : results.count
    }

    /// Fills the list with the rows that are on screen.
    private func showRows() {
        let rows = firstVisible..<firstVisible + visibleRows
        let position =
            results.count > rows.count
            ? "\(rows.lowerBound + 1)–\(rows.upperBound) of \(results.count)" : nil
        resultList.update(
            results: Array(results[rows]),
            selectedIndex: selectedIndex.map { $0 - firstVisible },
            position: position)
        resizePanelToFit()
    }

    /// Moves the rows on screen just far enough to include the selection.
    private func revealSelection() {
        guard let selectedIndex else { return }
        firstVisible = min(max(firstVisible, selectedIndex - visibleRows + 1), selectedIndex)
    }

    /// Scrolls the list, taking the selection along so it stays on screen.
    func scroll(by rows: Int) {
        let first = min(max(firstVisible + rows, 0), results.count - visibleRows)
        guard first != firstVisible, let selected = selectedIndex else { return }
        firstVisible = first
        selectedIndex = min(max(selected, first), first + visibleRows - 1)
        showRows()
    }

    /// Shows the selected app or file in Finder.
    @discardableResult
    func revealSelected() -> Bool {
        guard let index = selectedIndex, let url = results[index].fileURL else { return false }
        hide()
        NSWorkspace.shared.activateFileViewerSelecting([url])
        return true
    }

    func moveSelection(delta: Int) {
        guard !results.isEmpty else { return }
        let current = selectedIndex ?? 0
        let next = min(max(current + delta, 0), results.count - 1)
        selectedIndex = next
        let first = firstVisible
        revealSelection()
        if first == firstVisible {
            resultList.setSelectedIndex(next - first)
        } else {
            showRows()
        }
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

    /// Runs the 1st to 9th row on screen. Returns false if there is no such row.
    @discardableResult
    func activate(number: Int) -> Bool {
        guard (1...max(visibleRows, 1)).contains(number), !results.isEmpty else { return false }
        activate(at: firstVisible + number - 1)
        return true
    }

    func activate(at index: Int) {
        guard results.indices.contains(index) else { return }
        if results[index].searchesFiles {
            onlyFiles = true
            updateQuery(searchField.stringValue)
            return
        }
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
        case #selector(NSResponder.insertTab(_:)):
            // Always handled, so Tab never takes the focus out of the field.
            toggleMore()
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
