import AppKit

@MainActor
final class BarController: NSObject, NSWindowDelegate, NSTextFieldDelegate {
    private let panel: BarPanel
    private let searchField: NSTextField

    override init() {
        let rect = NSRect(origin: .zero, size: BarViews.barSize)
        self.panel = BarPanel(contentRect: rect)
        self.searchField = BarViews.searchField()

        super.init()

        panel.contentView = BarViews.backdrop(wrapping: BarViews.inputRow(searchField: searchField))
        panel.delegate = self
        panel.onEscape = { [weak self] in self?.hide() }
        searchField.delegate = self
    }

    func toggle() {
        if panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        positionPanel()
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(searchField)
    }

    func hide() {
        panel.orderOut(nil)
        searchField.stringValue = ""
    }

    func windowDidResignKey(_ notification: Notification) {
        hide()
    }

    func controlTextDidChange(_ obj: Notification) {
        // M2: dispatch searchField.stringValue to providers
    }

    func control(
        _ control: NSControl,
        textView: NSTextView,
        doCommandBy commandSelector: Selector
    ) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            hide()
            return true
        }
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            hide()
            return true
        }
        return false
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
