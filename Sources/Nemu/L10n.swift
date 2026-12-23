/**
 * [INPUT]: 依赖 Foundation 的 Locale.preferredLanguages。
 * [OUTPUT]: 对外提供 L10n 双语（中文 / English）本地化文案表，自动跟随系统语言并支持在系统设置中按应用覆写。
 * [POS]: Nemu 视图层与权限引导层的统一文案来源，杜绝硬编码与中英文散落，零中点分隔符。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation

// ============================================================================
// MARK: - 双语文案表（自动跟随系统首选语言：zh / en）
// ============================================================================

enum L10n {
    static var isChinese: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") ?? false
    }

    static var languageCode: String {
        isChinese ? "zh" : "en"
    }

    // ------------------------------------------------------------------------
    // MARK: 菜单栏弹窗与控件
    // ------------------------------------------------------------------------

    static var hoverMenuBarToggle: String {
        isChinese ? "悬停显示菜单栏" : "Show Menu Bar on Hover"
    }

    static var shortcutLabel: String {
        isChinese ? "快捷键" : "Shortcut"
    }

    static var launchAtLoginLabel: String {
        isChinese ? "登录时启动" : "Launch at Login"
    }

    static var reloadMenuBar: String {
        isChinese ? "重载菜单栏" : "Reload Menu Bar"
    }

    static var quitApp: String {
        isChinese ? "退出" : "Quit"
    }

    static var shortcutNotSet: String {
        isChinese ? "未设置" : "Not Set"
    }

    static var shortcutPressPrompt: String {
        isChinese ? "请按快捷键" : "Press Shortcut"
    }

    static var shortcutClearHelp: String {
        isChinese ? "清除快捷键" : "Clear Shortcut"
    }

    static var resetDefaultShortcut: String {
        isChinese ? "恢复默认快捷键" : "Reset Default Shortcut"
    }

    // ------------------------------------------------------------------------
    // MARK: 异常与权限状态
    // ------------------------------------------------------------------------

    static var permissionTitle: String {
        isChinese ? "需要完全磁盘访问权限" : "Full Disk Access Required"
    }

    static var permissionHint: String {
        isChinese ? "授权后即可读写系统菜单栏配置。" : "Grant access to read and toggle the menu bar preference."
    }

    static var startPermissionGuide: String {
        isChinese ? "开始授权引导" : "Start Permission Guide"
    }

    static var openSystemSettings: String {
        isChinese ? "打开系统设置" : "Open System Settings"
    }

    static var recheckPermission: String {
        isChinese ? "重新检测" : "Check Again"
    }

    static var unsupportedTitle: String {
        isChinese ? "需要 macOS 27 及以上版本" : "Requires macOS 27 or Later"
    }

    static func unsupportedDetail(_ version: String) -> String {
        isChinese ? "当前版本为 macOS \(version)。" : "Current system version is macOS \(version)."
    }

    static var readErrorTitle: String {
        isChinese ? "无法读取菜单栏配置" : "Unable to Read Menu Bar Setting"
    }

    static var retry: String {
        isChinese ? "重试" : "Retry"
    }

    // ------------------------------------------------------------------------
    // MARK: 状态提示与 Tooltip
    // ------------------------------------------------------------------------

    static func statusBarTooltip(enabled: Bool) -> String {
        if isChinese {
            return enabled
                ? "Nemu：已开启（左键切换，右键设置）"
                : "Nemu：已关闭（左键切换，右键设置）"
        }
        return enabled
            ? "Nemu: On (Click to toggle, right-click for settings)"
            : "Nemu: Off (Click to toggle, right-click for settings)"
    }

    static var permissionRequiredForShortcut: String {
        isChinese ? "请先授予完全磁盘访问权限" : "Grant Full Disk Access first"
    }

    static var reloadedNotice: String {
        isChinese ? "已重载菜单栏" : "Menu bar reloaded"
    }

    static func reloadFailedNotice(_ detail: String) -> String {
        isChinese ? "菜单栏重载失败：\(detail)" : "Reload failed: \(detail)"
    }

    static func launchAtLoginFailedNotice(_ detail: String) -> String {
        isChinese ? "登录项设置失败：\(detail)" : "Login item failed: \(detail)"
    }

    static func shortcutConflictWarning(_ display: String) -> String {
        isChinese ? "\(display) 已被其他功能占用，请更换" : "\(display) is already in use. Choose another."
    }
}
