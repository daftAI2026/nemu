/**
 * [INPUT]: 依赖 AppKit、SwiftUI、Observation 与同模块的 NemuViewModel、NemuPopoverView、PhosphorIcon。
 * [OUTPUT]: 对外提供 @MainActor 的 StatusBarController，实现左键一键切换、右键（或 ⌥+左键）展开原生设置弹窗。
 * [POS]: Nemu 的菜单栏交互控制器；弥补 SwiftUI MenuBarExtra 无法区分左右键的局限，零后台轮询、按状态变化驱动图标重绘。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import Observation
import SwiftUI

// ============================================================================
// MARK: - 菜单栏状态项控制器（左键即切，右键设参）
// ============================================================================

@MainActor
final class StatusBarController: NSObject {
    private let viewModel: NemuViewModel
    private let statusItem: NSStatusItem
    private lazy var popover: NSPopover = makePopover()

    init(viewModel: NemuViewModel) {
        self.viewModel = viewModel
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        configureStatusButton()
        observeViewModel()
    }

    // ------------------------------------------------------------------------
    // MARK: 状态栏按钮装配与左右键分发
    // ------------------------------------------------------------------------

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateStatusIcon()
    }

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePopover(relativeTo: sender)
            return
        }

        let isRightClick = event.type == .rightMouseUp
            || event.modifierFlags.contains(.control)
            || event.modifierFlags.contains(.option)

        if isRightClick {
            togglePopover(relativeTo: sender)
            return
        }

        // 左键：有权限时直接切换；未授权或异常时自动展开弹窗引导
        viewModel.refresh()
        if viewModel.state.canToggle {
            if popover.isShown {
                popover.performClose(sender)
            }
            viewModel.toggleHoverMode()
        } else {
            showPopover(relativeTo: sender)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 响应式同步菜单栏新月图标
    // ------------------------------------------------------------------------

    private func observeViewModel() {
        withObservationTracking {
            _ = viewModel.menuBarGlyph
            _ = viewModel.isMenuBarIconDimmed
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateStatusIcon()
                self.observeViewModel()
            }
        }
    }

    private func updateStatusIcon() {
        guard let button = statusItem.button else { return }
        button.image = PhosphorMenuBarImage.image(
            for: viewModel.menuBarGlyph,
            dimmed: viewModel.isMenuBarIconDimmed
        )
        button.toolTip = viewModel.state.isHoverModeEnabled
            ? "Nemu：已开启（左键切换，右键设置）"
            : "Nemu：已关闭（左键切换，右键设置）"
    }

    // ------------------------------------------------------------------------
    // MARK: 原生 NSPopover 管理
    // ------------------------------------------------------------------------

    private func makePopover() -> NSPopover {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: NemuPopoverView(viewModel: viewModel)
        )
        return popover
    }

    private func togglePopover(relativeTo button: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(button)
        } else {
            showPopover(relativeTo: button)
        }
    }

    private func showPopover(relativeTo button: NSStatusBarButton) {
        viewModel.refresh()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
}
