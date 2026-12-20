import AppKit
import Testing

@testable import PobuCore

@Test func commandNamesAreTheOnesInTheSpec() {
    for name in ["toggle", "show", "hide", "quit", "dump", "reload-config", "refresh-rates"] {
        #expect(Command(rawValue: name) != nil, "\(name)")
    }
    #expect(Command(rawValue: "explode") == nil)
    #expect(Command.usage.contains("debug-log"))
}

@Test func logRotatesOnlyWhenOverTheLimit() throws {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let log = folder.appendingPathComponent("pobu.log")
    try Data(count: 11).write(to: log)

    #expect(!Log.rotate(log, limit: 11))
    #expect(Log.rotate(log, limit: 10))
    #expect(!FileManager.default.fileExists(atPath: log.path))
    #expect(FileManager.default.fileExists(atPath: folder.path + "/pobu.log.1"))
}

@Test func dumpTextIncludesHotkey() {
    var settings = Settings()
    settings.hotKey = HotKey("opt+space")!
    let text = Command.dumpText(settings: settings, warnings: ["config line 2: bad"])
    #expect(text.contains("hotkey: opt+space"))
    #expect(text.contains("warning: config line 2: bad"))
}

@MainActor
@Test func applySettingsPreservesQueryAndUpdatesMaxResults() {
    _ = NSApplication.shared
    let apps = (1...6).map {
        AppEntry(name: "App\($0)", url: URL(fileURLWithPath: "/Applications/App\($0).app"))
    }
    let controller = BarController(providers: [AppProvider(apps: apps) { _ in }], maxResults: 6)
    controller.query = "app"
    #expect(controller.results.count == 6)

    var updated = Settings()
    updated.maxResults = 3
    controller.apply(settings: updated)
    controller.updateQuery(controller.query)
    #expect(controller.query == "app")
    #expect(controller.results.count == 3)
}

@MainActor
@Test func tabListsOtherUnitsAndTogglesBack() {
    _ = NSApplication.shared
    let controller = BarController(providers: [UnitProvider(copy: { _ in })])
    controller.query = "5 km"
    #expect(controller.results.count == 1)

    #expect(controller.toggleMore())
    #expect(controller.results.first?.title == "3.11 mi")
    #expect(controller.results.dropFirst().contains { $0.title == "5000 m" })
    #expect(controller.results.count <= 8)

    #expect(controller.toggleMore())
    #expect(controller.results.count == 1)

    controller.query = "safari"
    #expect(!controller.toggleMore())
}
