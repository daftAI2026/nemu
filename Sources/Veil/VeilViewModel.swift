/**
 * [INPUT]: 依赖 Foundation、AppKit、Observation、ServiceManagement 与 VeilCore 的 MenuBarHoverService。
 * [OUTPUT]: 对外提供 @MainActor @Observable 的 VeilViewModel 状态协调器。
 * [POS]: Veil 的视图模型层，按需触发状态探测与切换，零后台轮询、零定时器常驻。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import Foundation
import Observation
import ServiceManagement
import VeilCore

// ============================================================================
// MARK: - 主视图模型（按需刷新，零空闲消耗）
// ============================================================================

@MainActor
@Observable
final class VeilViewModel {
    private static let autoReloadKey = "veil.autoReloadMenuBar"
    private static let fullDiskAccessSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    )!

    private let service: MenuBarHoverService

    private(set) var state: MenuBarHoverState = .defaultVisible
    private(set) var isBusy = false
    private(set) var notice: String?
    private(set) var launchAtLoginEnabled = false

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
        refresh()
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

    // ------------------------------------------------------------------------
    // MARK: 偏好读取与切换
    // ------------------------------------------------------------------------

    func refresh() {
        state = service.readState()
        launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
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
