import AppKit
import Carbon
import Testing

@testable import PobuCore

@Test func defaultHotKeyIsCommandSpace() {
    let key = HotKey.defaultToggle
    #expect(key.keyCode == UInt32(kVK_Space))
    #expect(key.cocoaModifiers == .command)
}

@Test func multipleModifiersMapToCocoaFlags() {
    let key = HotKey(
        keyCode: UInt32(kVK_Space),
        modifiers: UInt32(cmdKey | optionKey | shiftKey)
    )
    #expect(key.cocoaModifiers == [.command, .option, .shift])
}
