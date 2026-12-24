/**
 * [INPUT]: Assets/Installer.png 提供浅色底图。AppKit 提供系统字体。
 * [OUTPUT]: 输出 600 × 360 点的双击安装背景。仅写入命令行指定的 PNG。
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

let artworkURL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("Assets/Installer.png")
guard let artwork = NSImage(contentsOf: artworkURL) else {
    throw CocoaError(.fileReadCorruptFile)
}
drawing.imageInterpolation = .high
artwork.draw(in: NSRect(origin: .zero, size: size))

// MARK: - Finder 预留底部 60 点。两行提示在可见区内上下对称。

func instruction(_ text: String, top: CGFloat) {
    let line = NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: 17, weight: .semibold),
        .foregroundColor: NSColor(srgbRed: 0.12, green: 0.12, blue: 0.14, alpha: 1)
    ])
    line.draw(at: NSPoint(x: (size.width - line.size().width) / 2,
                          y: size.height - top - line.size().height / 2))
}

instruction("双击安装", top: 47)
instruction("Double-click to install", top: 253)

NSGraphicsContext.restoreGraphicsState()

let destination = URL(fileURLWithPath: CommandLine.arguments[1])
try image.representation(using: .png, properties: [:])!.write(to: destination, options: .atomic)
