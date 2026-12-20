import AppKit
import Testing

@testable import PobuCore

@MainActor
@Test func warmUpCachesIcons() async {
    let url = URL(fileURLWithPath: "/System/Applications/Calculator.app")
    let cache = IconCache()
    #expect(!cache.isCached(url))

    await cache.warmUp([url]).value

    #expect(cache.isCached(url))
}
