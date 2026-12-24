/**
 * [INPUT]: SwiftUI 加载系统符号。NemuStyle 提供字号与时长。系统提供减弱动态效果设置。
 * [OUTPUT]: EyeGlyphView 将开关状态传给 EyeSymbol。Blink 在眨眼中点换符号。
 * [POS]: StatusBarController 的菜单栏图标。只变换系统符号，不绘制路径。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import SwiftUI

// ============================================================================
// MARK: - AppKit 边界（点击交给 NSStatusBarButton）
// ============================================================================

final class EyeGlyphView: NSHostingView<EyeSymbol> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func setHalfClosed(_ halfClosed: Bool) {
        guard halfClosed != rootView.halfClosed else { return }
        rootView = EyeSymbol(halfClosed: halfClosed)
    }
}

// ============================================================================
// MARK: - 原生 SF Symbols 眨眼过渡
// ============================================================================

struct EyeSymbol: View {
    let halfClosed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Blink(progress: halfClosed ? 1 : 0)
            .animation(reduceMotion ? nil : .linear(duration: NemuStyle.transitionDuration), value: halfClosed)
            .accessibilityHidden(true)
    }
}

struct Blink: View, Animatable {
    nonisolated var progress: Double

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    // 这对符号的 Magic Replace 会缩放整枚图标。仅压低高度，在最窄处换图。
    var symbolName: String { progress < 0.5 ? "eye" : "eye.half.closed" }
    var heightScale: Double {
        let minimum = 0.18
        let openness = cos(.pi * progress)
        return minimum + (1 - minimum) * openness * openness
    }

    var body: some View {
        Image(systemName: symbolName)
            .font(NemuStyle.body)
            .contentTransition(.identity)
            .scaleEffect(x: 1, y: heightScale)
            .frame(width: 20, height: 18)
    }
}
