/**
 * [INPUT]: 依赖 Foundation、AppKit、Observation、ServiceManagement、NemuCore 与 GlobalHotKeyCenter。
 * [OUTPUT]: 对外提供 @MainActor @Observable 的 NemuViewModel 状态协调器。
 * [POS]: 协调按需读写、授权修复与快捷键。重置前取消旧引导，禁止并发重置。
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
    private static let shortcutStorageKey = "nemu.globalShortcut"
    private static let shortcutDisabledSentinel = "disabled"
    private static let fullDiskAccessSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    )!

    private let service: MenuBarHoverService
    private var hotKeyCenter: GlobalHotKeyCenter?
    private var permissionGuide: PermissionGuideCoordinator?

    private(set) var state: MenuBarHoverState = .defaultVisible
    private(set) var isBusy = false
    private(set) var notice: String?
    private(set) var launchAtLoginEnabled = false
    private(set) var shortcut: HotKeyShortcut?
    private(set) var shortcutWarning: String?

    init(service: MenuBarHoverService = MenuBarHoverService()) {
        self.service = service
        self.shortcut = Self.loadSavedShortcut()
        self.hotKeyCenter = GlobalHotKeyCenter { [weak self] in
            self?.handleGlobalHotKeyTriggered()
        }
        self.permissionGuide = PermissionGuideCoordinator(service: service) { [weak self] verified in
            self?.state = verified
            self?.notice = nil
        }

        refresh()
        applyHotKeyRegistration(self.shortcut)
    }

    // ------------------------------------------------------------------------
    // MARK: 派生展示属性
    // ------------------------------------------------------------------------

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
        let verified = service.readState()
        if state == .permissionRequired, verified.canToggle { notice = nil }
        state = verified
        launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
    }

    func toggleHoverMode() {
        guard !isBusy else { return }
        if !state.canToggle {
            refresh()
            guard state.canToggle else {
                if case .permissionRequired = state {
                    notice = L10n.permissionRequiredForShortcut
                }
                return
            }
        }
        setHoverMode(!state.isHoverModeEnabled)
    }

    func setHoverMode(_ enabled: Bool) {
        guard !isBusy else { return }
        isBusy = true
        notice = nil
        // 乐观更新菜单栏图标与状态，写入后以磁盘真实状态校准（MenuBarAgent 实时监听，无需 killall 闪烁）
        state = enabled ? .enabled : .defaultVisible

        let service = self.service
        Task.detached(priority: .userInitiated) {
            let verifiedState = service.setEnabled(enabled)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.state = verifiedState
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
            let message: String?
            do {
                try service.restartMenuBarAgent()
                message = L10n.reloadedNotice
            } catch {
                message = L10n.reloadFailedNotice(error.localizedDescription)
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
        notice = nil
    }

    func resetShortcutToDefault() {
        notice = nil
        updateShortcut(.defaultToggle)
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
            shortcutWarning = L10n.shortcutConflictWarning(conflicted.displayString)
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
            notice = L10n.launchAtLoginFailedNotice(error.localizedDescription)
        }
    }

    func presentPermissionGuide() {
        guard !isBusy else { return }
        permissionGuide?.presentIfNeeded()
    }

    // MARK: - 仅用户确认后进入。失败时保留手动授权入口。

    func repairAccess() {
        guard !isBusy, state == .permissionRequired else { return }
        isBusy = true
        notice = nil
        permissionGuide?.close()
        let service = self.service
        Task {
            defer { isBusy = false }
            do {
                state = try await Task.detached(priority: .userInitiated) {
                    try service.resetDeniedAccess()
                }.value
                if state == .permissionRequired { permissionGuide?.present() }
            } catch {
                refresh()
                if state == .permissionRequired { notice = L10n.repairFailed }
            }
        }
    }

    func presentPermissionGuideOnLaunchIfNeeded() {
        if case .permissionRequired = state {
            permissionGuide?.presentIfNeeded()
        }
    }

    func openFullDiskAccessSettings() {
        NSWorkspace.shared.open(Self.fullDiskAccessSettingsURL)
    }

    func revealAppInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }

    func quit() {
        NSApplication.shared.terminate(nil)
    }
}
