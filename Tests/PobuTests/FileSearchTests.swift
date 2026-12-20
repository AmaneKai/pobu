import AppKit
import Testing

@testable import PobuCore

private let home = URL(fileURLWithPath: "/Users/me")

private func file(_ path: String) -> FoundFile {
    FoundFile(url: URL(fileURLWithPath: "/Users/me/\(path)"))
}

@Test func ranksExactNamesFirstAndDropsNoise() {
    let found = [
        "Code/app/Sources/PobuApp.swift", "Code/pobu", "notes/about pobu.txt",
        "Library/pobu", "Code/.build/pobu", "Code/node_modules/pobu", "Apps/Pobu.app/pobu",
        "Code/pobu/Pobu.icns",
    ].map(file)
    let names = FileRanker.rank(found, query: "pobu", home: home).map(\.url.lastPathComponent)

    #expect(names == ["pobu", "Pobu.icns", "PobuApp.swift", "about pobu.txt"])
}

@MainActor
private final class FakeSearch: FileSearching {
    var asked: [String] = []
    var reply: (@MainActor ([SearchResult]) -> Void)?

    func search(
        _ query: String, contents: Bool, completion: @escaping @MainActor ([SearchResult]) -> Void
    ) {
        asked.append(query)
        reply = completion
    }

    func cancel() { reply = nil }
}

@MainActor
@Test func filesArriveUnderTheAppsAndStaleOnesAreDropped() {
    _ = NSApplication.shared
    let search = FakeSearch()
    let apps = (1...8).map {
        AppEntry(name: "Pobu \($0)", url: URL(fileURLWithPath: "/Applications/Pobu \($0).app"))
    }
    let controller = BarController(providers: [AppProvider(apps: apps)], files: search)
    let found = (1...6).map {
        SpotlightFileSearch.result(file("Code/pobu\($0).txt").url, home: home)
    }

    controller.updateQuery("p")
    #expect(search.asked.isEmpty)

    controller.updateQuery("pobu")
    #expect(controller.results.count == 8)
    search.reply?(found)
    #expect(controller.results.count == 8)
    #expect(controller.results.filter { $0.section == "Files" }.count == 3)
    #expect(controller.results.last?.subtitle == "~/Code")

    let stale = search.reply
    controller.updateQuery("zzz")
    stale?(found)
    #expect(controller.results.isEmpty)
}

@MainActor
@Test func calculationsDoNotSearchFiles() {
    _ = NSApplication.shared
    let search = FakeSearch()
    let controller = BarController(providers: [MathProvider()], files: search)
    controller.updateQuery("4+23")

    #expect(search.asked.isEmpty)
}

@MainActor
@Test func searchFilesScrollsThroughMoreThanFitOnScreen() {
    _ = NSApplication.shared
    let search = FakeSearch()
    let controller = BarController(providers: [], files: search, showsFallbacks: true)
    controller.query = "pobu"
    controller.activate(at: controller.results.firstIndex { $0.searchesFiles } ?? 0)
    search.reply?(
        (1...30).map {
            SpotlightFileSearch.result(
                file("Code/pobu\($0).txt").url, home: home,
                section: SearchResult.contentsSection)
        })

    #expect(controller.results.count == 30)
    controller.moveSelection(delta: 20)
    #expect(controller.selectedIndex == 20)
    controller.scroll(by: 100)
    #expect(controller.selectedIndex == 22)
    controller.scroll(by: -100)
    #expect(controller.selectedIndex == 7)
}
