/**
 * [INPUT]: AppKit 提供系统字体、矢量路径和 Retina 位图。
 * [OUTPUT]: 输出 600 × 360 点的双语安装背景。仅写入命令行指定的 PNG。
 * [POS]: package-dmg.sh 的背景渲染器。Finder 负责图标和标签。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit

// MARK: - 2 倍位图，坐标以点计

guard CommandLine.arguments.count == 2 else { exit(2) }
let size = NSSize(width: 600, height: 360)
let image = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 720,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
    isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
image.size = size
let drawing = NSGraphicsContext(bitmapImageRep: image)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = drawing
let bounds = NSRect(origin: .zero, size: size)

func gray(_ value: CGFloat) -> NSColor {
    NSColor(srgbRed: value, green: value, blue: value, alpha: 1)
}

gray(0.984).setFill()
bounds.fill()

// MARK: - 两侧弧面留白。中央可见区为顶部 300 点。

for offset in [0.0, 38.0, 76.0] {
    let curve = NSBezierPath(ovalIn: NSRect(x: -151 - offset, y: -47 - offset,
                                            width: 902 + 2 * offset, height: 514 + 2 * offset))
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current?.cgContext.translateBy(x: 300, y: 210)
    NSGraphicsContext.current?.cgContext.rotate(by: .pi / 4)
    NSGraphicsContext.current?.cgContext.translateBy(x: -300, y: -210)
    curve.lineWidth = 2.0
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.23)
    shadow.shadowBlurRadius = 12
    shadow.shadowOffset = .zero
    shadow.set()
    gray(1).setStroke()
    curve.stroke()
    NSGraphicsContext.restoreGraphicsState()
}

func instruction(_ text: String, top: CGFloat) {
    let line = NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: 17, weight: .semibold),
        .foregroundColor: gray(0.07)
    ])
    line.draw(at: NSPoint(x: (size.width - line.size().width) / 2,
                          y: size.height - top - line.size().height / 2))
}

instruction("将 Nemu 拖入「应用程序」", top: 47)
instruction("Drag Nemu to Applications", top: 253)

let arrow = NSBezierPath()
arrow.lineWidth = 3
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
arrow.move(to: NSPoint(x: 278, y: 220))
arrow.line(to: NSPoint(x: 322, y: 220))
arrow.move(to: NSPoint(x: 311, y: 231))
arrow.line(to: NSPoint(x: 322, y: 220))
arrow.line(to: NSPoint(x: 311, y: 209))
gray(0.49).setStroke()
arrow.stroke()
NSGraphicsContext.restoreGraphicsState()

let destination = URL(fileURLWithPath: CommandLine.arguments[1])
try image.representation(using: .png, properties: [:])!.write(to: destination, options: .atomic)
