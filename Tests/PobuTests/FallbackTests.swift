import AppKit
import Testing

@testable import PobuCore

@MainActor
@Test func defineWordOpensTheDictionaryWithWhatWasTyped() {
    var opened: [URL] = []
    let rows = Fallbacks.results(for: " ice cream ", includeFiles: false) { opened.append($0) }
    #expect(rows.map(\.title) == ["Define Word"])
    #expect(rows.first?.section == "Use “ice cream” with…")

    rows[0].action()
    #expect(opened.first?.absoluteString == "dict://ice%20cream")
    #expect(Fallbacks.results(for: "  ", includeFiles: true).isEmpty)
}

@MainActor
private final class FilesOnly: FileSearching {
    func search(
        _ query: String, contents: Bool, completion: @escaping @MainActor ([SearchResult]) -> Void
    ) {
        completion([
            SpotlightFileSearch.result(
                URL(fileURLWithPath: "/Users/me/pob.txt"),
                home: URL(fileURLWithPath: "/Users/me"))
        ])
    }

    func cancel() {}
}

@MainActor
@Test func searchFilesShowsOnlyFilesAndKeepsTheBarOpen() {
    _ = NSApplication.shared
    let apps = [AppEntry(name: "Pobu", url: URL(fileURLWithPath: "/Applications/Pobu.app"))]
    let controller = BarController(
        providers: [AppProvider(apps: apps)], files: FilesOnly(), showsFallbacks: true)
    controller.show()
    controller.query = "pob"
    #expect(controller.results.prefix(3).map(\.title) == ["Pobu", "pob.txt", "Search Files"])

    #expect(controller.results[1].section == "Files")
    controller.activate(at: 2)
    #expect(controller.isVisible)
    #expect(controller.results.map(\.title) == ["pob.txt"])

    controller.query = ""
    controller.query = "pob"
    #expect(controller.results.count > 1)
    controller.hide()
}
