import Carbon
import Testing

@testable import PobuCore

@Test func defaultHotKeyIsCommandSpace() {
    let key = HotKey.defaultToggle
    #expect(key.keyCode == UInt32(kVK_Space))
    #expect(key.modifiers == UInt32(cmdKey))
}

@Test func matchesSystemShortcutWithTheSameKeys() {
    let key = HotKey.defaultToggle
    #expect(key.matches(keyCode: kVK_Space, modifiers: cmdKey))
    #expect(!key.matches(keyCode: kVK_Space, modifiers: cmdKey | optionKey))
    #expect(!key.matches(keyCode: kVK_Return, modifiers: cmdKey))
}

@Test func configNameRoundTrips() {
    for name in ["cmd+space", "opt+space", "ctrl+shift+k", "ctrl+opt+shift+cmd+return"] {
        #expect(HotKey(name)?.configName == name, "\(name)")
    }
}
