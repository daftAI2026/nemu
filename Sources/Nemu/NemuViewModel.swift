/**
 * [INPUT]: 依赖 Foundation、AppKit、Observation、ServiceManagement、NemuCore 与 GlobalHotKeyCenter。
 * [OUTPUT]: 对外提供 @MainActor @Observable 的 NemuViewModel 状态协调器。
 * [POS]: Nemu 的视图模型层，按需探测与切换偏好、管理可自定义全局热键与登录启动，零后台轮询、零定时器常驻。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import Foundation
import NemuCore
import Observation
import ServiceManagement

// ============================================================================
// MARK: - 主视图模型（按需刷新，零空闲消耗）
// ============================================================================

@MainActor
@Observable
final class NemuViewModel {
    private static let autoReloadKey = "nemu.autoReloadMenuBar"
    private static let shortcutStorageKey = "nemu.globalShortcut"
    private static let shortcutDisabledSentinel = "disabled"
    private static let fullDiskAccessSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    )!

    private let service: MenuBarHoverService
    private var hotKeyCenter: GlobalHotKeyCenter?

    private(set) var state: MenuBarHoverState = .defaultVisible
    private(set) var isBusy = false
    private(set) var notice: String?
    private(set) var launchAtLoginEnabled = false
    private(set) var shortcut: HotKeyShortcut?
    private(set) var shortcutWarning: String?

    var autoReloadMenuBar: Bool {
        didSet {
            UserDefaults.standard.set(autoReloadMenuBar, forKey: Self.autoReloadKey)
        }
    }

    init(service: MenuBarHoverService = MenuBarHoverService()) {
        self.service = service
        if UserDefaults.standard.object(forKey: Self.autoReloadKey) == nil {
            self.autoReloadMenuBar = true
        } else {
            self.autoReloadMenuBar = UserDefaults.standard.bool(forKey: Self.autoReloadKey)
        }

        self.shortcut = Self.loadSavedShortcut()
        self.hotKeyCenter = GlobalHotKeyCenter { [weak self] in
            self?.handleGlobalHotKeyTriggered()
        }

        refresh()
        applyHotKeyRegistration(self.shortcut)
    }

    // ------------------------------------------------------------------------
    // MARK: 派生展示属性
    // ------------------------------------------------------------------------

    var menuBarGlyph: PhosphorGlyph {
        state.isHoverModeEnabled ? .eyeClosedBold : .eyeBold
    }

    var isMenuBarIconDimmed: Bool {
        if case .permissionRequired = state { return true }
        if case .unsupportedOS = state { return true }
        return false
    }

    var hasShortcutConflict: Bool {
        shortcutWarning != nil
    }

    var isDefaultShortcut: Bool {
        shortcut == .defaultToggle
    }

    // ------------------------------------------------------------------------
    // MARK: 偏好读取与切换
    // ------------------------------------------------------------------------

    func refresh() {
        state = service.readState()
        launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
    }

    func toggleHoverMode() {
        let current = service.readState()
        state = current
        guard current.canToggle else {
            if case .permissionRequired = current {
                notice = "请先授予 Nemu 完全磁盘访问权限后再使用快捷键"
            }
            return
        }
        setHoverMode(!current.isHoverModeEnabled)
    }

    func setHoverMode(_ enabled: Bool) {
        guard !isBusy else { return }
        isBusy = true
        notice = nil

        let service = self.service
        let shouldReload = self.autoReloadMenuBar

        Task.detached(priority: .userInitiated) {
            let nextState = service.setEnabled(enabled)
            var reloadNote: String?

            if shouldReload, nextState.canToggle {
                do {
                    try service.restartMenuBarAgent()
                    reloadNote = enabled ? "已开启并重载菜单栏" : "已恢复默认并重载菜单栏"
                } catch {
                    reloadNote = "偏好已写入，但重载 MenuBarAgent 失败：\(error.localizedDescription)"
                }
            } else if nextState.canToggle {
                reloadNote = enabled ? "已写入开启配置" : "已删除配置（恢复默认）"
            }

            await MainActor.run { [weak self] in
                guard let self else { return }
                self.state = nextState
                self.notice = reloadNote
                self.isBusy = false
            }
        }
    }

    func reloadMenuBarAgent() {
        guard !isBusy else { return }
        isBusy = true
        notice = nil

        let service = self.service
        Task.detached(priority: .userInitiated) {
            let message: String
            do {
                try service.restartMenuBarAgent()
                message = "已重载 MenuBarAgent"
            } catch {
                message = "重载失败：\(error.localizedDescription)"
            }

            await MainActor.run { [weak self] in
                guard let self else { return }
                self.notice = message
                self.isBusy = false
            }
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 自定义全局快捷键与冲突处理
    // ------------------------------------------------------------------------

    /// 录制期间临时暂停已注册热键，避免旧组合被误触发；取消录制后自动恢复
    func setShortcutRecording(_ recording: Bool) {
        if recording {
            hotKeyCenter?.unregister()
        } else {
            applyHotKeyRegistration(shortcut)
        }
    }

    func updateShortcut(_ candidate: HotKeyShortcut) {
        if let validationError = candidate.validate() {
            shortcutWarning = validationError.localizedDescription
            applyHotKeyRegistration(shortcut)
            return
        }

        shortcut = candidate
        Self.saveShortcut(candidate)
        applyHotKeyRegistration(candidate)
    }

    func clearShortcut() {
        shortcut = nil
        shortcutWarning = nil
        Self.saveShortcut(nil)
        hotKeyCenter?.unregister()
        notice = "已关闭全局快捷键"
    }

    func resetShortcutToDefault() {
        updateShortcut(.defaultToggle)
        if shortcutWarning == nil {
            notice = "已恢复默认快捷键 \(HotKeyShortcut.defaultToggle.displayString)"
        }
    }

    private func handleGlobalHotKeyTriggered() {
        toggleHoverMode()
    }

    private func applyHotKeyRegistration(_ target: HotKeyShortcut?) {
        guard let hotKeyCenter else { return }
        let result = hotKeyCenter.register(target)
        switch result {
        case .disabled, .active:
            shortcutWarning = nil
        case let .conflict(conflicted, _):
            shortcutWarning = "\(conflicted.displayString) 已被系统或其他应用占用，请点击更换"
        }
    }

    private static func loadSavedShortcut() -> HotKeyShortcut? {
        let defaults = UserDefaults.standard
        if defaults.string(forKey: shortcutStorageKey) == shortcutDisabledSentinel {
            return nil
        }
        guard let data = defaults.data(forKey: shortcutStorageKey),
              let decoded = try? JSONDecoder().decode(HotKeyShortcut.self, from: data)
        else {
            return .defaultToggle
        }
        return decoded
    }

    private static func saveShortcut(_ shortcut: HotKeyShortcut?) {
        let defaults = UserDefaults.standard
        if let shortcut, let data = try? JSONEncoder().encode(shortcut) {
            defaults.set(data, forKey: shortcutStorageKey)
        } else {
            defaults.set(shortcutDisabledSentinel, forKey: shortcutStorageKey)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 系统集成（登录启动、权限跳转、定位 App、复制命令）
    // ------------------------------------------------------------------------

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
            notice = nil
        } catch {
            launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
            notice = "登录项设置失败：\(error.localizedDescription)"
        }
    }

    func openFullDiskAccessSettings() {
        NSWorkspace.shared.open(Self.fullDiskAccessSettingsURL)
    }

    func revealAppInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }

    func copyTerminalCommand(enable: Bool) {
        let command = enable
            ? MenuBarHoverPreference.enableTerminalCommand
            : MenuBarHoverPreference.restoreTerminalCommand
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(command, forType: .string)
        notice = enable ? "已复制开启命令" : "已复制恢复默认命令"
    }

    func quit() {
        NSApplication.shared.terminate(nil)
    }
}
