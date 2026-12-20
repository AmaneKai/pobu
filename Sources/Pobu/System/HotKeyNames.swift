import Carbon

extension HotKey {
    private static let modifierNames: [String: Int] = [
        "cmd": cmdKey, "opt": optionKey, "alt": optionKey, "ctrl": controlKey, "shift": shiftKey,
    ]

    private static let keyNames: [String: Int] = [
        "space": kVK_Space, "return": kVK_Return, "tab": kVK_Tab,
        "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D, "e": kVK_ANSI_E,
        "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H, "i": kVK_ANSI_I, "j": kVK_ANSI_J,
        "k": kVK_ANSI_K, "l": kVK_ANSI_L, "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O,
        "p": kVK_ANSI_P, "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
        "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X, "y": kVK_ANSI_Y,
        "z": kVK_ANSI_Z, "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
        "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8,
        "9": kVK_ANSI_9,
    ]

    /// Reads names such as `cmd+space`. Needs cmd, opt or ctrl, so it can't swallow typing.
    init?(_ name: String) {
        var parts = name.lowercased().split(separator: "+", omittingEmptySubsequences: false)
            .map(String.init)
        guard let key = parts.popLast().flatMap({ Self.keyNames[$0] }) else { return nil }

        var modifiers = 0
        for part in parts {
            guard let bit = Self.modifierNames[part] else { return nil }
            modifiers |= bit
        }
        guard modifiers & (cmdKey | optionKey | controlKey) != 0 else { return nil }
        self.init(keyCode: UInt32(key), modifiers: UInt32(modifiers))
    }

    /// Formats the hotkey in config syntax, such as `cmd+space`.
    var configName: String {
        var parts: [String] = []
        let bits = Int(modifiers)
        if bits & controlKey != 0 { parts.append("ctrl") }
        if bits & optionKey != 0 { parts.append("opt") }
        if bits & shiftKey != 0 { parts.append("shift") }
        if bits & cmdKey != 0 { parts.append("cmd") }
        let key =
            Self.keyNames.first { $0.value == Int(keyCode) }?.key ?? "key\(keyCode)"
        parts.append(key)
        return parts.joined(separator: "+")
    }
}
