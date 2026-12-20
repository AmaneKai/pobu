import AppKit
import Testing

@testable import PobuCore

private func entry(_ name: String) -> AppEntry {
    AppEntry(name: name, url: URL(fileURLWithPath: "/Applications/\(name).app"))
}

private func temporaryFile() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("pobu-usage-\(UUID().uuidString)/usage.json")
}

@Test func savesCountsAndSurvivesABrokenFile() throws {
    let file = temporaryFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }

    let store = UsageStore(fileURL: file)
    store.record("/a")
    store.record("/a")
    store.flush()
    #expect(UsageStore(fileURL: file).all["/a"]?.count == 2)

    try Data("broken".utf8).write(to: file)
    #expect(UsageStore(fileURL: file).all.isEmpty)
}

@MainActor
@Test func openedAppsRankHigherAndAreListedWhenEmpty() {
    let file = temporaryFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    let apps = ["Calculator", "Calendar", "Safari"].map(entry)
    let usage = UsageStore(fileURL: file)
    let provider = AppProvider(apps: apps, usage: usage) { _ in }
    #expect(provider.answer(for: "") == nil)

    provider.answer(for: "calen")?.first?.action()
    #expect(provider.answer(for: "cal")?.map(\.title) == ["Calendar", "Calculator"])
    provider.answer(for: "saf")?.first?.action()
    #expect(provider.answer(for: "")?.map(\.title) == ["Safari", "Calendar"])

    let hidden = AppProvider(apps: apps, usage: usage, showRecent: false) { _ in }
    #expect(hidden.answer(for: "") == nil)
}

@MainActor
@Test func aClearlyBetterNameStillBeatsAFavourite() {
    let file = temporaryFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    let usage = UsageStore(fileURL: file)
    for _ in 0..<50 { usage.record("/Applications/Xcode.app") }
    let provider = AppProvider(apps: ["Xcode", "Code"].map(entry), usage: usage) { _ in }

    #expect(provider.answer(for: "code")?.first?.title == "Code")
}
