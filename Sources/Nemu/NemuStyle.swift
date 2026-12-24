/**
 * [INPUT]: 依赖 AppKit 与 SwiftUI，复用 Hoopoe 已确认的 OKLCH 中性色表与几何节奏。
 * [OUTPUT]: 对外提供 NemuStyle 唯一视觉 token 入口（OKLCH 语义色板、13/12pt 字号、4/6/8/12/16/24pt 间距、0.5pt 线宽与共享 250ms 时长及 SwiftUI ease-out 动效）。
 * [POS]: Nemu 视图层的共享表现契约，只定义视觉 token，不持有业务状态。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import SwiftUI

// ============================================================================
// MARK: - 视觉 Token（对齐 Hoopoe OKLCH 中性色表与几何节奏）
// ============================================================================

enum NemuStyle {
    // 字体：14pt 品牌标题 / 13pt 正文 / 12pt 辅助（3 档，最小 12pt）
    static let brand = Font.system(size: 14, weight: .bold)
    static let body = Font.system(size: 13)
    static let bodyMedium = Font.system(size: 13, weight: .medium)
    static let small = Font.system(size: 12)
    static let smallMedium = Font.system(size: 12, weight: .medium)

    // 线宽与动效
    static let hairlineWidth: CGFloat = 0.5
    static let transitionDuration: TimeInterval = 0.25
    static let transition = Animation.easeOut(duration: transitionDuration)

    // 间距节奏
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

    // 语义色角色：复用 Hoopoe 完整 OKLCH 中性色表 + 原生系统状态色
    enum Colors {
        static let primaryText = Palette.foreground
        static let secondaryText = Palette.mutedForeground
        static let tertiaryText = Palette.ring
        static let primary = Palette.primary
        static let subtleFill = Palette.secondary
        static let separator = Palette.border
        static let error = Palette.destructive
        static let warning = Color(nsColor: .systemOrange)
        static let accent = Color(nsColor: .controlAccentColor)
    }

    // Hoopoe 同源 OKLCH 中性色表（L, C, H, alpha）
    private enum Palette {
        static let foreground = paletteColor(light: (0.145, 0, 0, 1), dark: (0.985, 0, 0, 1))
        static let primary = paletteColor(light: (0.205, 0, 0, 1), dark: (0.922, 0, 0, 1))
        static let secondary = paletteColor(light: (0.97, 0, 0, 1), dark: (0.269, 0, 0, 1))
        static let mutedForeground = paletteColor(light: (0.556, 0, 0, 1), dark: (0.708, 0, 0, 1))
        static let border = paletteColor(light: (0.922, 0, 0, 1), dark: (1, 0, 0, 0.1))
        static let ring = paletteColor(light: (0.708, 0, 0, 1), dark: (0.556, 0, 0, 1))
        static let destructive = paletteColor(light: (0.577, 0.245, 27.325, 1), dark: (0.704, 0.191, 22.216, 1))
    }
}

// ============================================================================
// MARK: - OKLCH -> sRGB 转换（同源 Hoopoe）
// ============================================================================

private func paletteColor(
    light: (Double, Double, Double, Double),
    dark: (Double, Double, Double, Double)
) -> Color {
    Color(nsColor: NSColor(name: nil) { appearance in
        paletteSRGB(appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)
    })
}

private func paletteSRGB(_ value: (Double, Double, Double, Double)) -> NSColor {
    let (lightness, chroma, hue, alpha) = value
    let radians = hue * .pi / 180
    let a = chroma * cos(radians)
    let b = chroma * sin(radians)
    let l = pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3)
    let m = pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3)
    let s = pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3)

    func encode(_ linear: Double) -> Double {
        let encoded = linear <= 0.0031308 ? 12.92 * linear : 1.055 * pow(linear, 1 / 2.4) - 0.055
        return min(1, max(0, encoded))
    }

    return NSColor(
        srgbRed: encode(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
        green: encode(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
        blue: encode(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
        alpha: alpha
    )
}
