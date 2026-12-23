/**
 * [INPUT]: 依赖 AppKit、SwiftUI、Observation、Symbols 与同模块的 NemuViewModel、NemuPopoverView。
 * [OUTPUT]: 对外提供 @MainActor 的 StatusBarController，实现左键零延迟切换（配 SF Symbols eye ↔ eye.half.closed Magic Replace 原生动画）与右键居中对齐设置弹窗。
 * [POS]: Nemu 的菜单栏状态项控制器；原生响应左右键，零后台轮询、按状态变化驱动 SF Symbols 过渡动画。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import Observation
import SwiftUI
import Symbols

// ============================================================================
// MARK: - 菜单栏状态项控制器（左键即切 + SF Symbols 动画，右键设参）
// ============================================================================

@MainActor
final class StatusBarController: NSObject {
    private let viewModel: NemuViewModel
    private let statusItem: NSStatusItem
    private let symbolImageView = PassThroughSymbolImageView()
    private var lastSymbolName: String?
    private lazy var popover: NSPopover = makePopover()

    init(viewModel: NemuViewModel) {
        self.viewModel = viewModel
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        configureStatusButton()
        observeViewModel()
    }

    // ------------------------------------------------------------------------
    // MARK: 状态栏按钮与透传 SF Symbol 视图装配
    // ------------------------------------------------------------------------

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        symbolImageView.imageScaling = .scaleProportionallyDown
        symbolImageView.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        symbolImageView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(symbolImageView)

        NSLayoutConstraint.activate([
            symbolImageView.centerXAnchor.constraint(equalTo: button.centerXAnchor),
            symbolImageView.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            symbolImageView.widthAnchor.constraint(equalToConstant: 20),
            symbolImageView.heightAnchor.constraint(equalToConstant: 18),
        ])

        updateStatusIcon(animated: false)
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
    // MARK: 响应式同步 SF Symbols（eye ↔ eye.half.closed 原生 Magic Replace 动画）
    // ------------------------------------------------------------------------

    private func observeViewModel() {
        withObservationTracking {
            _ = viewModel.menuBarSymbolName
            _ = viewModel.isMenuBarIconDimmed
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateStatusIcon(animated: true)
                self.observeViewModel()
            }
        }
    }

    private func updateStatusIcon(animated: Bool) {
        guard let button = statusItem.button else { return }
        let symbolName = viewModel.menuBarSymbolName
        guard let symbolImage = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Nemu") else {
            return
        }
        symbolImage.isTemplate = true

        symbolImageView.alphaValue = viewModel.isMenuBarIconDimmed ? 0.45 : 1.0
        if animated, lastSymbolName != nil, lastSymbolName != symbolName {
            symbolImageView.setSymbolImage(symbolImage, contentTransition: .replace.magic(fallback: .replace))
        } else {
            symbolImageView.image = symbolImage
        }
        lastSymbolName = symbolName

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

// ============================================================================
// MARK: - 透传点击事件的原生 NSImageView（不遮挡 NSStatusBarButton 交互）
// ============================================================================

@MainActor
private final class PassThroughSymbolImageView: NSImageView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}
