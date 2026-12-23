/**
 * [INPUT]: 依赖 Testing、Foundation 与 NemuCore 的 HotKeyShortcut、HotKeyModifiers、HotKeyValidationError。
 * [OUTPUT]: 验证默认快捷键 ⌃⌥⌘M、修饰键顺序、系统保留键拦截、不支持键码拒收及 Codable 序列化往返。
 * [POS]: NemuCoreTests 的快捷键领域契约测试集。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation
import Testing
@testable import NemuCore

@Suite("HotKeyShortcut")
struct HotKeyShortcutTests {
    @Test("默认快捷键为低冲突三修饰组合 ⌃⌥⌘M 且通过校验")
    func defaultShortcutIsValidAndLowCollision() {
        let shortcut = HotKeyShortcut.defaultToggle
        #expect(shortcut.displayString == "⌃⌥⌘M")
        #expect(shortcut.validate() == nil)
    }

    @Test("缺少主修饰键（裸键或仅 Shift）被拒绝")
    func rejectsMissingPrimaryModifier() {
        let bare = HotKeyShortcut(keyCode: 46, modifiers: [])
        let shiftOnly = HotKeyShortcut(keyCode: 46, modifiers: [.shift])
        #expect(bare.validate() == .missingPrimaryModifier)
        #expect(shiftOnly.validate() == .missingPrimaryModifier)
    }

    @Test("拦截系统高冲突保留快捷键（如 ⌘Space、⌘Q、⌘M、⇧⌘4）")
    func rejectsSystemReservedShortcuts() {
        let spotlight = HotKeyShortcut(keyCode: 49, modifiers: [.command])
        let quit = HotKeyShortcut(keyCode: 12, modifiers: [.command])
        let minimize = HotKeyShortcut(keyCode: 46, modifiers: [.command])
        let screenshot = HotKeyShortcut(keyCode: 21, modifiers: [.command, .shift])

        for shortcut in [spotlight, quit, minimize, screenshot] {
            if case .systemReserved = shortcut.validate() {
                // 预期命中系统保留拦截
            } else {
                Issue.record("预期 \(shortcut.displayString) 命中 systemReserved")
            }
        }
    }

    @Test("未映射键码被拒绝")
    func rejectsUnknownKeyCode() {
        let unknown = HotKeyShortcut(keyCode: 999, modifiers: [.control, .command])
        #expect(unknown.validate() == .unsupportedKeyCode)
    }

    @Test("Codable 序列化与反序列化保持一致")
    func roundTripsThroughJSON() throws {
        let original = HotKeyShortcut(keyCode: 45, modifiers: [.control, .option, .shift, .command])
        #expect(original.displayString == "⌃⌥⇧⌘N")

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(HotKeyShortcut.self, from: data)
        #expect(decoded == original)
    }
}
