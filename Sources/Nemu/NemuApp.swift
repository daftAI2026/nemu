/**
 * [INPUT]: 依赖 SwiftUI、AppKit 与同模块的 NemuViewModel、StatusBarController。
 * [OUTPUT]: 定义 @main 入口 NemuApp 及 NemuAppDelegate，驱动左键即切、右键设参的菜单栏常驻体验。
 * [POS]: Nemu 应用唯一入口，无主窗口、无 Dock 图标，所有设置界面均由纯 SwiftUI 渲染。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import SwiftUI

// ============================================================================
// MARK: - 应用入口与生命周期装配
// ============================================================================

@main
struct NemuApp: App {
    @NSApplicationDelegateAdaptor(NemuAppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

@MainActor
final class NemuAppDelegate: NSObject, NSApplicationDelegate {
    private var viewModel: NemuViewModel?
    private var statusBarController: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let vm = NemuViewModel()
        viewModel = vm
        statusBarController = StatusBarController(viewModel: vm)
        vm.presentPermissionGuideOnLaunchIfNeeded()
    }
}
