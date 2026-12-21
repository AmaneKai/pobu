import Carbon

struct HotKey: Equatable, Sendable {
    let keyCode: UInt32
    let modifiers: UInt32

    static let defaultToggle = HotKey(
        keyCode: UInt32(kVK_Space),
        modifiers: UInt32(cmdKey)
    )

    /// True if a macOS shortcut uses the same keys. macOS reports modifiers as Carbon bits.
    func matches(keyCode: Int, modifiers: Int) -> Bool {
        let mask = cmdKey | optionKey | controlKey | shiftKey
        return keyCode == Int(self.keyCode) && modifiers & mask == Int(self.modifiers)
    }
}

@MainActor
final class HotKeyManager {
    private static let signature: OSType = 0x504F_4255  // "POBU"
    private static let hotKeyID: UInt32 = 1

    private var handlerRef: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?
    private var onPress: @MainActor () -> Void
    /// The key that is registered now, so a failed change can put it back.
    private var current: HotKey?

    init(onPress: @escaping @MainActor () -> Void) {
        self.onPress = onPress
    }

    static func isSystemReserved(_ hotKey: HotKey) -> Bool {
        var rawHotKeys: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&rawHotKeys) == noErr,
            let entries = rawHotKeys?.takeRetainedValue() as? [[String: Any]]
        else {
            return false
        }

        return entries.contains { entry in
            guard let enabled = entry[kHISymbolicHotKeyEnabled as String] as? Bool, enabled,
                let code = entry[kHISymbolicHotKeyCode as String] as? Int,
                let modifiers = entry[kHISymbolicHotKeyModifiers as String] as? Int
            else {
                return false
            }
            return hotKey.matches(keyCode: code, modifiers: modifiers)
        }
    }

    /// A key that fails to register leaves the previous one working.
    @discardableResult
    func register(_ hotKey: HotKey) -> OSStatus {
        let previous = current
        let status = install(hotKey)
        if status == noErr {
            current = hotKey
        } else if let previous, previous != hotKey, install(previous) == noErr {
            current = previous
        }
        return status
    }

    private func install(_ hotKey: HotKey) -> OSStatus {
        unregister()

        if Self.isSystemReserved(hotKey) {
            Log.write(
                "warning: hotkey is reserved by macOS (e.g. Spotlight). Disable Spotlight's "
                    + "shortcut in System Settings > Keyboard > Keyboard Shortcuts > Spotlight."
            )
        }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, _, userData in
            guard let userData else { return OSStatus(eventNotHandledErr) }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            MainActor.assumeIsolated {
                manager.onPress()
            }
            return noErr
        }

        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handlerRef
        )
        guard installStatus == noErr else { return installStatus }

        let id = EventHotKeyID(signature: Self.signature, id: Self.hotKeyID)
        let status = RegisterEventHotKey(
            hotKey.keyCode,
            hotKey.modifiers,
            id,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        if status != noErr {
            unregister()
        }
        return status
    }

    func unregister() {
        current = nil
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }
}
