import AppKit
import Testing

@testable import PobuCore

@MainActor
struct CopyShortcutTests {
    private func commandC(in panel: NSPanel) -> NSEvent {
        NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: .command,
            timestamp: 0,
            windowNumber: panel.windowNumber,
            context: nil,
            characters: "c",
            charactersIgnoringModifiers: "c",
            isARepeat: false,
            keyCode: 8
        )!
    }

    private func makePanel() -> (BarPanel, NSTextField) {
        _ = NSApplication.shared
        let panel = BarPanel(contentRect: NSRect(x: 0, y: 0, width: 300, height: 56))
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 30))
        panel.contentView?.addSubview(field)
        panel.makeFirstResponder(field)
        return (panel, field)
    }

    @Test func commandCCopiesAnswerWhenNothingIsHighlighted() {
        let (panel, field) = makePanel()
        field.stringValue = "2+2"
        (panel.firstResponder as? NSTextView)?.setSelectedRange(NSRange(location: 3, length: 0))
        var copies = 0
        panel.onCopy = {
            copies += 1
            return true
        }

        #expect(panel.performKeyEquivalent(with: commandC(in: panel)))
        #expect(copies == 1)
    }

    @Test func commandCLeavesHighlightedFieldTextAlone() {
        let (panel, field) = makePanel()
        field.stringValue = "2+2"
        (panel.firstResponder as? NSTextView)?.selectAll(nil)
        var copies = 0
        panel.onCopy = {
            copies += 1
            return true
        }

        #expect(panel.hasHighlightedText)
        _ = panel.performKeyEquivalent(with: commandC(in: panel))
        #expect(copies == 0)
    }

    @Test func commandCWorksWithCapsLockOn() {
        let (panel, _) = makePanel()
        panel.onCopy = { true }
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [.command, .capsLock], timestamp: 0,
            windowNumber: panel.windowNumber, context: nil, characters: "C",
            charactersIgnoringModifiers: "C", isARepeat: false, keyCode: 8)!

        #expect(panel.performKeyEquivalent(with: event))
    }

    @Test func controllerCopiesSelectedAnswer() {
        _ = NSApplication.shared
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let controller = BarController(
            providers: [MathProvider(), AppProvider(apps: [])], pasteboard: pasteboard)
        controller.updateQuery("2+3*4")
        #expect(controller.results.first?.copyText == "14")
        #expect(controller.copySelected())
        #expect(pasteboard.string(forType: .string) == "14")

        controller.updateQuery("")
        #expect(!controller.copySelected())
    }

    @Test func mathAnswerComesBeforeApps() {
        _ = NSApplication.shared
        let apps = [AppEntry(name: "2+2 Pad", url: URL(fileURLWithPath: "/Applications/Pad.app"))]
        let controller = BarController(providers: [MathProvider(), AppProvider(apps: apps)])
        controller.updateQuery("2+2")
        #expect(controller.results.map(\.title) == ["4", "2+2 Pad"])
    }
}
