/**
 * [INPUT]: 依赖 AppKit（系统语义 NSColor）与 SwiftUI。
 * [OUTPUT]: 对外提供 NemuStyle 唯一视觉 token 入口（Apple 原生 UI Colors、12/13pt 字号、4/6/8/12/16/24pt 间距、0.5pt 描边与 250ms ease-out 动效）。
 * [POS]: Nemu 视图层的共享表现契约，只定义视觉 token，不持有业务状态；所有子视图共享同一色板与几何档位。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import SwiftUI

// ============================================================================
// MARK: - 视觉 Token（Apple 原生 UI Colors + 统一几何节奏）
// ============================================================================

enum NemuStyle {
    // 字体：仅保留 13pt / 12pt 两档，最小 12pt，用字重与颜色建立层级
    static let brand = Font.system(size: 13, weight: .semibold)
    static let body = Font.system(size: 13)
    static let bodyMedium = Font.system(size: 13, weight: .medium)
    static let small = Font.system(size: 12)
    static let smallMedium = Font.system(size: 12, weight: .medium)
    static let keycap = Font.system(size: 12, weight: .medium, design: .monospaced)

    // 线宽与动效
    static let hairlineWidth: CGFloat = 0.5
    static let transition = Animation.easeOut(duration: 0.25)

    // 间距节奏（与系统及 Hoopoe 保持一致）
    enum Space {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 6
        static let md: CGFloat = 8
        static let lg: CGFloat = 12
        static let xl: CGFloat = 16
        static let xxl: CGFloat = 24
    }

    // 圆角仅保留功能必需档位
    enum Radius {
        static let small: CGFloat = Space.sm // 6pt
    }

    // 100% Apple 原生 UI Colors（自动适配浅色、深色、高对比度与系统强调色）
    enum Colors {
        static let label = Color(nsColor: .labelColor)
        static let secondaryLabel = Color(nsColor: .secondaryLabelColor)
        static let tertiaryLabel = Color(nsColor: .tertiaryLabelColor)
        static let separator = Color(nsColor: .separatorColor)
        static let accent = Color(nsColor: .controlAccentColor)
        static let subtleFill = Color(nsColor: .quaternaryLabelColor).opacity(0.45)
        static let accentFill = Color(nsColor: .controlAccentColor).opacity(0.12)
        static let warning = Color(nsColor: .systemOrange)
        static let warningFill = Color(nsColor: .systemOrange).opacity(0.12)
        static let error = Color(nsColor: .systemRed)
        static let errorFill = Color(nsColor: .systemRed).opacity(0.12)
    }
}
