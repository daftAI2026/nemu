/**
 * [INPUT]: 依赖 SwiftUI 与同模块的 VeilViewModel、VeilPopoverView、PhosphorIcon。
 * [OUTPUT]: 定义 @main 入口 VeilApp，以纯 SwiftUI MenuBarExtra 驻留系统菜单栏。
 * [POS]: Veil 应用唯一入口，无主窗口、无 Dock 图标，仅响应菜单栏点击展开弹窗。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import SwiftUI

// ============================================================================
// MARK: - 纯 SwiftUI 菜单栏应用入口
// ============================================================================

@main
struct VeilApp: App {
    @State private var viewModel = VeilViewModel()

    var body: some Scene {
        MenuBarExtra {
            VeilPopoverView(viewModel: viewModel)
        } label: {
            Image(
                nsImage: PhosphorMenuBarImage.image(
                    for: viewModel.menuBarGlyph,
                    dimmed: viewModel.isMenuBarIconDimmed
                )
            )
            .accessibilityLabel("Veil")
        }
        .menuBarExtraStyle(.window)
    }
}
