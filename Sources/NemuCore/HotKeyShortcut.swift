/**
 * [INPUT]: 依赖 Foundation；零 UI/Carbon 依赖，保持 NemuCore 纯粹可测。
 * [OUTPUT]: 对外提供 HotKeyModifiers、HotKeyValidationError、HotKeyShortcut（含默认低冲突组合 ⌃⌥⌘M、符号展示与保留键拦截）。
 * [POS]: NemuCore 的快捷键领域模型，为 GlobalHotKeyCenter 与 ShortcutRecorderButton 提供统一契约与冲突前置校验。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation

// ============================================================================
// MARK: - 修饰键位图（独立于 Carbon / AppKit 的纯值类型）
// ============================================================================

public struct HotKeyModifiers: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: UInt32

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    public static let control = HotKeyModifiers(rawValue: 1 << 0)
    public static let option = HotKeyModifiers(rawValue: 1 << 1)
    public static let shift = HotKeyModifiers(rawValue: 1 << 2)
    public static let command = HotKeyModifiers(rawValue: 1 << 3)

    /// 是否包含 ⌃ / ⌥ / ⌘ 至少其一（纯 Shift + 字母会劫持正常输入，禁止作为全局热键）
    public var hasPrimaryModifier: Bool {
        contains(.control) || contains(.option) || contains(.command)
    }

    /// 按 macOS 标准顺序排列的修饰符符号：⌃ ⌥ ⇧ ⌘
    public var symbolString: String {
        var result = ""
        if contains(.control) { result += "⌃" }
        if contains(.option) { result += "⌥" }
        if contains(.shift) { result += "⇧" }
        if contains(.command) { result += "⌘" }
        return result
    }
}

// ============================================================================
// MARK: - 冲突与合法性校验错误
// ============================================================================

public enum HotKeyValidationError: Error, LocalizedError, Equatable, Sendable {
    case missingPrimaryModifier
    case unsupportedKeyCode
    case systemReserved(String)

    public var errorDescription: String? {
        let isChinese = Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") ?? false
        switch self {
        case .missingPrimaryModifier:
            return isChinese ? "至少需要包含 ⌘、⌥ 或 ⌃ 修饰键" : "Include at least one of ⌘, ⌥, or ⌃"
        case .unsupportedKeyCode:
            return isChinese ? "不支持该按键，请改用字母、数字或功能键" : "Unsupported key. Use a letter, number, or function key."
        case let .systemReserved(reason):
            return isChinese ? "与系统快捷键冲突（\(reason)），请更换" : "Conflicts with a system shortcut (\(reason)). Choose another."
        }
    }
}

// ============================================================================
// MARK: - 全局快捷键模型
// ============================================================================

public struct HotKeyShortcut: Codable, Hashable, Sendable {
    /// Carbon 虚拟键码（kVK_ANSI_*）
    public let keyCode: UInt32
    public let modifiers: HotKeyModifiers

    public init(keyCode: UInt32, modifiers: HotKeyModifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    /// 默认低冲突三修饰组合：⌃⌥⌘M（Control + Option + Command + M）
    public static let defaultToggle = HotKeyShortcut(
        keyCode: 46, // kVK_ANSI_M
        modifiers: [.control, .option, .command]
    )

    /// 可读快捷键文本，例如 "⌃⌥⌘M"
    public var displayString: String {
        modifiers.symbolString + (Self.keySymbol(for: keyCode) ?? "Key(\(keyCode))")
    }

    /// 校验该快捷键是否适合作为全局热键，提前拦截单键与高冲突系统组合
    public func validate() -> HotKeyValidationError? {
        guard modifiers.hasPrimaryModifier else {
            return .missingPrimaryModifier
        }
        guard Self.keySymbol(for: keyCode) != nil else {
            return .unsupportedKeyCode
        }
        if let reservedReason = Self.reservedSystemShortcuts[self] {
            return .systemReserved(reservedReason)
        }
        return nil
    }

    // ------------------------------------------------------------------------
    // MARK: 高冲突系统保留快捷键黑名单
    // ------------------------------------------------------------------------

    private static let reservedSystemShortcuts: [HotKeyShortcut: String] = [
        .init(keyCode: 49, modifiers: [.command]): "聚焦搜索 ⌘Space",
        .init(keyCode: 49, modifiers: [.control]): "切换输入法 ⌃Space",
        .init(keyCode: 48, modifiers: [.command]): "切换应用 ⌘Tab",
        .init(keyCode: 12, modifiers: [.command]): "退出应用 ⌘Q",
        .init(keyCode: 12, modifiers: [.control, .command]): "锁定屏幕 ⌃⌘Q",
        .init(keyCode: 13, modifiers: [.command]): "关闭窗口 ⌘W",
        .init(keyCode: 4, modifiers: [.command]): "隐藏应用 ⌘H",
        .init(keyCode: 46, modifiers: [.command]): "最小化窗口 ⌘M",
        .init(keyCode: 8, modifiers: [.command]): "拷贝 ⌘C",
        .init(keyCode: 9, modifiers: [.command]): "粘贴 ⌘V",
        .init(keyCode: 7, modifiers: [.command]): "剪切 ⌘X",
        .init(keyCode: 0, modifiers: [.command]): "全选 ⌘A",
        .init(keyCode: 6, modifiers: [.command]): "撤销 ⌘Z",
        .init(keyCode: 1, modifiers: [.command]): "保存 ⌘S",
        .init(keyCode: 20, modifiers: [.command, .shift]): "系统截屏 ⇧⌘3",
        .init(keyCode: 21, modifiers: [.command, .shift]): "系统截屏 ⇧⌘4",
        .init(keyCode: 23, modifiers: [.command, .shift]): "系统录屏 ⇧⌘5",
    ]

    // ------------------------------------------------------------------------
    // MARK: ANSI 键码到显示符号映射（兼容 macOS 物理键位）
    // ------------------------------------------------------------------------

    public static func keySymbol(for keyCode: UInt32) -> String? {
        keyCodeTable[keyCode]
    }

    private static let keyCodeTable: [UInt32: String] = [
        // 字母区
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
        8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
        16: "Y", 17: "T", 31: "O", 32: "U", 34: "I", 35: "P", 37: "L",
        38: "J", 40: "K", 45: "N", 46: "M",
        // 数字与标点
        18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5", 24: "=",
        25: "9", 26: "7", 27: "-", 28: "8", 29: "0", 30: "]", 33: "[",
        39: "'", 41: ";", 42: "\\", 43: ",", 44: "/", 47: ".", 50: "`",
        // 常用控制键
        36: "↩", 48: "⇥", 49: "Space",
        // 方向键
        123: "←", 124: "→", 125: "↓", 126: "↑",
        // 功能键
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
    ]
}
