/**
 * [INPUT]: Swift Testing 读取 Blink 的插值状态。AppKit 加载系统符号。
 * [OUTPUT]: 验证符号来源、眨眼中点、往返高度与点击透传。
 * [POS]: NemuTests 的菜单栏视图测试。不创建状态项，不写系统偏好。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import Testing
@testable import Nemu

@MainActor
@Suite("EyeGlyphView")
struct EyeGlyphViewTests {
    @Test("两个端点均为原尺寸 SF Symbols")
    func nativeEndpoints() {
        for (progress, name) in [(0.0, "eye"), (1.0, "eye.half.closed")] {
            let frame = Blink(progress: progress)
            #expect(frame.symbolName == name)
            #expect(frame.heightScale == 1)
            #expect(NSImage(systemSymbolName: frame.symbolName, accessibilityDescription: nil) != nil)
        }
    }

    @Test("眨眼最窄处切换符号。往返轨迹对称且不消失")
    func blink() {
        var frame = Blink(progress: 0)
        let minimum = Blink(progress: 0.5).heightScale
        #expect(minimum > 0 && minimum < 0.3)
        for step in 0...20 {
            let progress = Double(step) / 20
            frame.animatableData = progress
            #expect(frame.symbolName == (step < 10 ? "eye" : "eye.half.closed"))
            #expect(frame.heightScale >= minimum && frame.heightScale <= 1)
            #expect(abs(frame.heightScale - Blink(progress: 1 - progress).heightScale) < 1e-10)
        }
    }

    @Test("启动直接显示半合眼，重复同步不改变目标，点击交给按钮")
    func statusItem() {
        let eye = EyeGlyphView(rootView: EyeSymbol(halfClosed: true))
        eye.frame.size = eye.fittingSize
        #expect(eye.frame.size == NSSize(width: 20, height: 18))
        #expect(eye.hitTest(NSPoint(x: 10, y: 9)) == nil)
        #expect(eye.rootView.halfClosed)
        eye.setHalfClosed(false)
        eye.setHalfClosed(false)
        #expect(!eye.rootView.halfClosed)
    }
}
