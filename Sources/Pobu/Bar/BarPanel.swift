import AppKit

final class BarPanel: NSPanel {
    var onEscape: (() -> Void)?
    /// Called for ⌘C when no text is highlighted. Returns true if it copied something.
    var onCopy: (() -> Bool)?

    /// Called for ⌘1 to ⌘9. Returns true if there was a result to run.
    var onNumber: ((Int) -> Bool)?

    /// Called for ⌘Return. Returns true if there was something to show in Finder.
    var onReveal: (() -> Bool)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .floating
        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .transient,
            .ignoresCycle,
        ]

        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isMovableByWindowBackground = false
        animationBehavior = .none
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let isCommandOnly =
            event.type == .keyDown
            && event.modifierFlags.intersection([.command, .option, .control, .shift]) == .command
        guard isCommandOnly, let key = event.charactersIgnoringModifiers?.lowercased() else {
            return super.performKeyEquivalent(with: event)
        }
        if key == "\r" && onReveal?() == true {
            return true
        }
        if key == "c" && !hasHighlightedText, onCopy?() == true {
            return true
        }
        if let number = Int(key), (1...9).contains(number), onNumber?(number) == true {
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    /// True when the user has text selected in the search field, so ⌘C should copy that.
    var hasHighlightedText: Bool {
        guard let editor = firstResponder as? NSTextView else { return false }
        return editor.selectedRange().length > 0
    }

    override func cancelOperation(_ sender: Any?) {
        onEscape?()
    }
}
