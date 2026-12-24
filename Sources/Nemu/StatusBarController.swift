/**
 * [INPUT]: 依赖 AppKit、SwiftUI、Observation 与同模块的 NemuViewModel、NemuPopoverView、EyeGlyphView。
 * [OUTPUT]: 对外提供 @MainActor 的 StatusBarController，实现左键零延迟切换（原生 SF Symbols 眨眼过渡）与右键居中对齐设置弹窗。
 * [POS]: Nemu 的菜单栏状态项控制器；原生响应左右键，零后台轮询、按状态变化驱动眨眼过渡。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import Observation
import SwiftUI

// ============================================================================
// MARK: - 菜单栏状态项控制器（左键切换，右键设参）
// ============================================================================

@MainActor
final class StatusBarController: NSObject {
    private let viewModel: NemuViewModel
    private let statusItem: NSStatusItem
    private let eyeView: EyeGlyphView
    private lazy var popover: NSPopover = makePopover()

    init(viewModel: NemuViewModel) {
        self.viewModel = viewModel
        self.eyeView = EyeGlyphView(rootView: EyeSymbol(halfClosed: viewModel.state.isHoverModeEnabled))
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        configureStatusButton()
        observeViewModel()
    }

    // ------------------------------------------------------------------------
    // MARK: 状态栏按钮与眼睛视图装配
    // ------------------------------------------------------------------------

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        button.setAccessibilityLabel("Nemu")
        eyeView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(eyeView)

        NSLayoutConstraint.activate([
            eyeView.centerXAnchor.constraint(equalTo: button.centerXAnchor),
            eyeView.centerYAnchor.constraint(equalTo: button.centerYAnchor),
        ])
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

        // 左键：有权限时零延迟直接切换；未授权时直接拉起 CUA 交互式授权引导
        if viewModel.state.canToggle {
            if popover.isShown {
                popover.performClose(sender)
            }
            viewModel.toggleHoverMode()
        } else {
            viewModel.refresh()
            if viewModel.state.canToggle {
                viewModel.toggleHoverMode()
            } else if case .permissionRequired = viewModel.state {
                if popover.isShown {
                    popover.performClose(sender)
                }
                viewModel.presentPermissionGuide()
            } else {
                showPopover(relativeTo: sender)
            }
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 响应式同步符号状态（睁眼 ↔ 半合眼）
    // ------------------------------------------------------------------------

    private func observeViewModel() {
        withObservationTracking {
            updateStatusIcon()
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.observeViewModel()
            }
        }
    }

    private func updateStatusIcon() {
        guard let button = statusItem.button else { return }
        eyeView.alphaValue = viewModel.isMenuBarIconDimmed ? 0.45 : 1.0
        let enabled = viewModel.state.isHoverModeEnabled
        eyeView.setHalfClosed(enabled)
        button.toolTip = L10n.statusBarTooltip(enabled: enabled)
    }

    // ------------------------------------------------------------------------
    // MARK: 原生 NSPopover 管理
    // ------------------------------------------------------------------------

    private func makePopover() -> NSPopover {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        let hostingController = NSHostingController(
            rootView: NemuPopoverView(viewModel: viewModel)
        )
        hostingController.sizingOptions = .preferredContentSize
        popover.contentViewController = hostingController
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
        // 关键修复：必须在 show() 前完成 SwiftUI 布局并写入精确 contentSize，
        // 否则 NSPopover 会按旧尺寸计算箭头位置，展开后导致顶部箭头相对窗口偏右。
        if let hosting = popover.contentViewController {
            hosting.view.layoutSubtreeIfNeeded()
            let fitted = hosting.view.fittingSize
            if fitted.width > 0, fitted.height > 0 {
                popover.contentSize = fitted
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
}
