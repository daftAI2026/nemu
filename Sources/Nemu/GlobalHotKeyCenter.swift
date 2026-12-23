/**
 * [INPUT]: 依赖 Carbon.HIToolbox 与 NemuCore 的 HotKeyShortcut。
 * [OUTPUT]: 对外提供 GlobalHotKeyRegistrationState 与 @MainActor 的 GlobalHotKeyCenter 全局热键管理器。
 * [POS]: Nemu 的系统级热键桥接层，基于 RegisterEventHotKey 实现零辅助功能权限、空闲 0% CPU 且带实时冲突检测的全局触发。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Carbon.HIToolbox
import Foundation
import NemuCore

// ============================================================================
// MARK: - 全局热键注册状态
// ============================================================================

enum GlobalHotKeyRegistrationState: Equatable {
    case disabled
    case active(HotKeyShortcut)
    case conflict(HotKeyShortcut, OSStatus)
}

// ============================================================================
// MARK: - Carbon 全局热键中心（零权限 / 零轮询 / 实时冲突感知）
// ============================================================================

@MainActor
final class GlobalHotKeyCenter {
    private static let signature: OSType = 0x4E454D55 // 'NEMU'
    private static let hotKeyID: UInt32 = 1

    nonisolated(unsafe) private var eventHandlerRef: EventHandlerRef?
    nonisolated(unsafe) private var hotKeyRef: EventHotKeyRef?
    private let onTrigger: @MainActor () -> Void

    private(set) var registrationState: GlobalHotKeyRegistrationState = .disabled

    init(onTrigger: @escaping @MainActor () -> Void) {
        self.onTrigger = onTrigger
        installEventHandler()
    }

    deinit {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 注册 / 注销热键
    // ------------------------------------------------------------------------

    @discardableResult
    func register(_ shortcut: HotKeyShortcut?) -> GlobalHotKeyRegistrationState {
        unregister()

        guard let shortcut else {
            registrationState = .disabled
            return registrationState
        }

        let id = EventHotKeyID(signature: Self.signature, id: Self.hotKeyID)
        var newRef: EventHotKeyRef?
        let status = RegisterEventHotKey(
            shortcut.keyCode,
            Self.carbonModifiers(from: shortcut.modifiers),
            id,
            GetApplicationEventTarget(),
            OptionBits(kEventHotKeyExclusive),
            &newRef
        )

        if status == noErr, let newRef {
            hotKeyRef = newRef
            registrationState = .active(shortcut)
        } else {
            hotKeyRef = nil
            registrationState = .conflict(shortcut, status)
        }
        return registrationState
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        registrationState = .disabled
    }

    // ------------------------------------------------------------------------
    // MARK: Carbon 事件安装与修饰键映射
    // ------------------------------------------------------------------------

    private func installEventHandler() {
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let userData = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData -> OSStatus in
                guard let userData, let event else { return OSStatus(eventNotHandledErr) }

                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr,
                      hotKeyID.signature == GlobalHotKeyCenter.signature,
                      hotKeyID.id == GlobalHotKeyCenter.hotKeyID
                else {
                    return OSStatus(eventNotHandledErr)
                }

                let center = Unmanaged<GlobalHotKeyCenter>.fromOpaque(userData).takeUnretainedValue()
                Task { @MainActor in
                    center.onTrigger()
                }
                return noErr
            },
            1,
            &eventSpec,
            userData,
            &eventHandlerRef
        )
    }

    private static func carbonModifiers(from modifiers: HotKeyModifiers) -> UInt32 {
        var flags: UInt32 = 0
        if modifiers.contains(.command) { flags |= UInt32(cmdKey) }
        if modifiers.contains(.option) { flags |= UInt32(optionKey) }
        if modifiers.contains(.control) { flags |= UInt32(controlKey) }
        if modifiers.contains(.shift) { flags |= UInt32(shiftKey) }
        return flags
    }
}
