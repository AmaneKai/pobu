import AppKit
import Carbon
import Testing

@testable import PobuCore

@Test func readsSettings() {
    let (settings, warnings) = Settings.parse(
        """
        # comment
        hotkey opt+space
        max-results 5
        show-recent off
        default-currency jpy
        currency off
        currency-refresh 12
        """)

    #expect(warnings.isEmpty)
    #expect(settings.hotKey == HotKey(keyCode: UInt32(kVK_Space), modifiers: UInt32(optionKey)))
    #expect(settings.maxResults == 5)
    #expect(!settings.showRecent)
    #expect(settings.defaultCurrency == "JPY")
    #expect(!settings.currencyFetch)
    #expect(settings.currencyRefreshHours == 12)
}

@Test func wrongLinesChangeNothingAndSayWhy() {
    let (settings, warnings) = Settings.parse(
        "hotkey space\nmax-results 99\ncurrency maybe\nnonsense 1\n\nalias a b")

    #expect(settings == Settings())
    #expect(warnings.count == 5)
    #expect(warnings[1] == "config line 2: max-results must be 1 to 8")
    #expect(warnings[4].hasPrefix("config line 6:"))
}

@Test func hotKeyNeedsAModifierAndAKnownKey() {
    #expect(HotKey("cmd+space") == .defaultToggle)
    #expect(HotKey("ctrl+shift+k") != nil)
    for name in ["k", "shift+k", "cmd+", "cmd+nope", "hyper+k", ""] {
        #expect(HotKey(name) == nil, "\(name)")
    }
}

@Test func onlyOneCopyCanHoldTheLock() {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("pobu-lock-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: url) }

    var first = InstanceLock(url: url)
    #expect(first != nil)
    #expect(InstanceLock(url: url) == nil)
    first = nil
    #expect(InstanceLock(url: url) != nil)
}
