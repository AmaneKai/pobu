import AppKit
import Testing
import os

@testable import PobuCore

@MainActor
@Test func commandNumberRunsThatResult() {
    _ = NSApplication.shared
    var opened: [String] = []
    let apps = ["Game A", "Game B"].map {
        AppEntry(name: $0, url: URL(fileURLWithPath: "/Applications/\($0).app"))
    }
    let provider = AppProvider(apps: apps) { opened.append($0.lastPathComponent) }
    let controller = BarController(providers: [provider])
    controller.updateQuery("game")
    let panel = BarPanel(contentRect: .zero)
    panel.onNumber = { controller.activate(number: $0) }
    let event = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
        windowNumber: panel.windowNumber, context: nil, characters: "2",
        charactersIgnoringModifiers: "2", isARepeat: false, keyCode: 19)!

    #expect(!controller.activate(number: 9))
    #expect(panel.performKeyEquivalent(with: event))
    #expect(opened == ["Game B.app"])
}

@Test func watcherAndRescanPickUpNewAndRemovedApps() async throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("pobu-watch-\(UUID().uuidString)")
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: root) }

    let provider = AppProvider(directories: [root], extraApps: [])
    let changes = OSAllocatedUnfairLock(initialState: 0)
    let watcher = DirectoryWatcher(directories: [root], latency: 0.1) {
        provider.rescan()
        changes.withLock { $0 += 1 }
    }
    defer { withExtendedLifetime(watcher) {} }
    #expect(provider.answer(for: "zzz") == nil)

    let app = root.appendingPathComponent("Zzz Test.app")
    try fm.createDirectory(at: app, withIntermediateDirectories: true)
    for _ in 0..<100 where provider.answer(for: "zzz") == nil {
        try await Task.sleep(for: .milliseconds(100))
    }
    #expect(provider.answer(for: "zzz")?.first?.title == "Zzz Test")
    #expect(changes.withLock { $0 } > 0)

    try fm.removeItem(at: app)
    for _ in 0..<100 where provider.answer(for: "zzz") != nil {
        try await Task.sleep(for: .milliseconds(100))
    }
    #expect(provider.answer(for: "zzz") == nil)
}
