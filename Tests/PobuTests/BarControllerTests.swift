import AppKit
import Testing

@testable import PobuCore

@MainActor
struct BarControllerTests {
    private static let sampleApps: [AppEntry] = [
        AppEntry(
            name: "Visual Studio Code",
            url: URL(fileURLWithPath: "/Applications/Visual Studio Code.app")),
        AppEntry(name: "VSCodium", url: URL(fileURLWithPath: "/Applications/VSCodium.app")),
        AppEntry(name: "Safari", url: URL(fileURLWithPath: "/Applications/Safari.app")),
        AppEntry(
            name: "Calculator", url: URL(fileURLWithPath: "/System/Applications/Calculator.app")),
        AppEntry(name: "Calendar", url: URL(fileURLWithPath: "/System/Applications/Calendar.app")),
    ]

    private func makeController(
        apps: [AppEntry] = Self.sampleApps,
        onOpen: @escaping @MainActor @Sendable (URL) -> Void = { _ in }
    ) -> BarController {
        _ = NSApplication.shared
        let provider = AppProvider(apps: apps, openApp: onOpen)
        return BarController(providers: [provider])
    }

    @Test func typingQueryShowsMatchesAndGrowsDownwardKeepingTopEdgeFixed() {
        let controller = makeController()
        let initialTopY = controller.panelFrame.maxY
        #expect(controller.panelFrame.height == BarViews.barSize.height)

        controller.updateQuery("vsc")

        #expect(controller.results.map(\.title) == ["VSCodium", "Visual Studio Code"])
        #expect(controller.selectedIndex == 0)
        #expect(controller.panelFrame.height > BarViews.barSize.height)
        #expect(controller.panelFrame.maxY == initialTopY)
    }

    @Test func emptyOrUnmatchedQueryCollapsesBackToInputRow() {
        let controller = makeController()
        let initialTopY = controller.panelFrame.maxY

        controller.updateQuery("vsc")
        #expect(controller.panelFrame.height > BarViews.barSize.height)

        controller.updateQuery("zzzzzz")
        #expect(controller.results.isEmpty)
        #expect(controller.selectedIndex == nil)
        #expect(controller.panelFrame.height == BarViews.barSize.height)
        #expect(controller.panelFrame.maxY == initialTopY)

        controller.updateQuery("cal")
        #expect(controller.results.count == 2)

        controller.updateQuery("")
        #expect(controller.results.isEmpty)
        #expect(controller.selectedIndex == nil)
        #expect(controller.panelFrame.height == BarViews.barSize.height)
        #expect(controller.panelFrame.maxY == initialTopY)
    }

    @Test func resultsAreCappedAtEight() {
        let manyApps = (1...12).map { i in
            AppEntry(name: "App \(i)", url: URL(fileURLWithPath: "/Applications/App \(i).app"))
        }
        let controller = makeController(apps: manyApps)

        controller.updateQuery("app")

        #expect(controller.results.count == 8)
    }

    @Test func arrowNavigationMovesAndClampsSelection() {
        let controller = makeController()
        controller.updateQuery("vsc")
        #expect(controller.selectedIndex == 0)

        controller.moveSelection(delta: -1)
        #expect(controller.selectedIndex == 0)

        controller.moveSelection(delta: 1)
        #expect(controller.selectedIndex == 1)

        controller.moveSelection(delta: 1)
        #expect(controller.selectedIndex == 1)

        controller.moveSelection(delta: -1)
        #expect(controller.selectedIndex == 0)
    }

    @Test func activateSelectedOpensSelectedAppAndResetsBar() {
        var opened: [URL] = []
        let controller = makeController { url in
            opened.append(url)
        }

        controller.updateQuery("vsc")
        controller.moveSelection(delta: 1)
        controller.activateSelected()

        #expect(opened == [URL(fileURLWithPath: "/Applications/Visual Studio Code.app")])
        #expect(controller.results.isEmpty)
        #expect(controller.selectedIndex == nil)
        #expect(controller.panelFrame.height == BarViews.barSize.height)
    }

    @Test func activateAtIndexOpensClickedRowAndResetsBar() {
        var opened: [URL] = []
        let controller = makeController { url in
            opened.append(url)
        }

        controller.updateQuery("cal")
        controller.activate(at: 1)

        #expect(opened == [URL(fileURLWithPath: "/System/Applications/Calendar.app")])
        #expect(controller.results.isEmpty)
        #expect(controller.panelFrame.height == BarViews.barSize.height)
    }

    @Test func hideResetsWithoutOpeningApp() {
        var opened: [URL] = []
        let controller = makeController { url in
            opened.append(url)
        }

        controller.updateQuery("safari")
        #expect(controller.results.count == 1)

        controller.hide()

        #expect(opened.isEmpty)
        #expect(controller.results.isEmpty)
        #expect(controller.selectedIndex == nil)
        #expect(controller.panelFrame.height == BarViews.barSize.height)
    }

    @Test func enterWithNoMatchesDoesNotOpenAnything() {
        var opened: [URL] = []
        let controller = makeController { url in
            opened.append(url)
        }

        controller.updateQuery("nope")
        controller.activateSelected()

        #expect(opened.isEmpty)
    }
}
