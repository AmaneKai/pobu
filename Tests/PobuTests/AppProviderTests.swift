import AppKit
import Testing

@testable import PobuCore

private func entry(_ name: String) -> AppEntry {
    AppEntry(name: name, url: URL(fileURLWithPath: "/Applications/\(name).app"))
}

@Test func fakeAppListReturnsRankedResults() throws {
    let provider = AppProvider(
        apps: [entry("Avast Secure"), entry("Visual Studio Code"), entry("VSCodium")]
    )
    let titles = try #require(provider.answer(for: "vsc")).map(\.title)
    #expect(titles == ["VSCodium", "Visual Studio Code", "Avast Secure"])
}

@Test func tiesSortByName() throws {
    let provider = AppProvider(apps: [entry("Calendar"), entry("Calculator")])
    let titles = try #require(provider.answer(for: "cal")).map(\.title)
    #expect(titles == ["Calculator", "Calendar"])
}

@Test func resultsAreCappedAtMax() throws {
    let apps = (1...12).map { entry("App \($0)") }
    let results = try #require(AppProvider(apps: apps).answer(for: "app"))
    #expect(results.count == 8)
}

@Test func emptyOrUnmatchedQueryReturnsNil() {
    let provider = AppProvider(apps: [entry("Safari")])
    #expect(provider.answer(for: "") == nil)
    #expect(provider.answer(for: "   ") == nil)
    #expect(provider.answer(for: "zzz") == nil)
}

@MainActor
@Test func actionOpensAppURL() throws {
    var opened: [URL] = []
    let provider = AppProvider(apps: [entry("Safari")], openApp: { opened.append($0) })
    let results = try #require(provider.answer(for: "saf"))
    results[0].action()
    #expect(opened == [URL(fileURLWithPath: "/Applications/Safari.app")])
}

@Test func scanFindsOneLevelOfSubfoldersOnly() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("pobu-scan-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }

    let dirs = [
        "Top.app",
        "Utilities/Sub.app",
        "Utilities/Deep/TooDeep.app",
        "Wrapper.app/Contents/Inner.app",
    ]
    for dir in dirs {
        try fm.createDirectory(
            at: root.appendingPathComponent(dir),
            withIntermediateDirectories: true
        )
    }

    let names = AppProvider.scan(directories: [root], extraApps: []).map(\.name).sorted()
    #expect(names == ["Sub", "Top", "Wrapper"])
}

@Test func scanKeepsHiddenAppsAndAddsExtraApps() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("pobu-scan-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }

    var hidden = root.appendingPathComponent("Apps/Hidden.app")
    let extra = root.appendingPathComponent("Elsewhere/Extra.app")
    for url in [hidden, extra, root.appendingPathComponent("Apps/.Dot.app")] {
        try fm.createDirectory(at: url, withIntermediateDirectories: true)
    }
    var values = URLResourceValues()
    values.isHidden = true
    try hidden.setResourceValues(values)

    let apps = AppProvider.scan(
        directories: [root.appendingPathComponent("Apps")],
        extraApps: [extra, root.appendingPathComponent("Missing.app")]
    )
    #expect(apps.map(\.name).sorted() == ["Extra", "Hidden"])
}
