/**
 * [INPUT]: SwiftUI 复用 EyeGlyphView 的 Blink。AppKit 提供指针。NemuStyle 决定眨眼时长。
 * [OUTPUT]: 标准输出写入 1920x1080、60 fps 的 BGRA 帧。FFmpeg 将帧编码为循环短片。
 * [POS]: 独立的离线演示入口。只模拟 Finder 菜单。不抓屏，不读写菜单栏偏好。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import SwiftUI

// MARK: - 时间线：点击、悬停、移开、恢复

private func ramp(_ t: Double, _ start: Double, _ duration: Double) -> Double {
    min(1, max(0, (t - start) / duration))
}

private func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }

private struct Scene {
    static let fps = 60
    static let seconds = 8
    static let scale = 4
    static let width = 480
    static let height = 270
    static let eyeX = 451.0
    static let enable = 1.12
    static let restore = 6.56
    private static let arrive = 3.34
    private static let leave = 4.29
    let time: Double

    // 指针热点落在按钮内侧，避开眼睛中央。
    private static let rest = CGPoint(x: 321, y: 112)
    private static let click = CGPoint(x: eyeX + 4, y: 19)
    private static let below = CGPoint(x: 207, y: 100)
    private static let hover = CGPoint(x: 207, y: 17)
    private static let moves: [(start: Double, end: Double, to: CGPoint, bow: Double)] = [
        (0.30, 0.94, click, -7),
        (1.50, 2.35, below, 21),
        (2.86, arrive, hover, 0),
        (leave, 4.86, below, 0),
        (5.49, 6.37, click, 22),
        (6.97, 7.66, rest, 8),
    ]

    var pointer: CGPoint {
        var from = Self.rest
        for move in Self.moves {
            if time <= move.start { break }
            if time < move.end {
                let p = ease(ramp(time, move.start, move.end - move.start))
                return CGPoint(x: from.x + (move.to.x - from.x) * p,
                               y: from.y + (move.to.y - from.y) * p + move.bow * 4 * p * (1 - p))
            }
            from = move.to
        }
        return from
    }

    var highlight: Double {
        [Self.enable, Self.restore].map {
            ease(ramp(time, $0 - 0.13, 0.05)) - ease(ramp(time, $0, 0.18))
        }.max() ?? 0
    }

    @MainActor var blink: Double {
        ramp(time, Self.enable, NemuStyle.transitionDuration)
            - ramp(time, Self.restore, NemuStyle.transitionDuration)
    }

    var visibility: Double {
        1 - ease(ramp(time, Self.enable + 0.10, 0.25))
            + ease(ramp(time, Self.arrive - 0.07, 0.19))
            - ease(ramp(time, Self.leave + 0.24, 0.23))
            + ease(ramp(time, Self.restore + 0.09, 0.24))
    }
}

// MARK: - 静态蓝天：用多尺度噪声沿视线采样云层

private enum Sky {
    private static func value(_ i: Int) -> Double {
        var seed = UInt32(truncatingIfNeeded: i) &* 0x9e3779b9
        seed = (seed ^ (seed >> 16)) &* 0x7feb352d
        seed = (seed ^ (seed >> 15)) &* 0x846ca68b
        return Double(seed ^ (seed >> 16)) / Double(UInt32.max)
    }

    private static func noise(_ x: Double, _ y: Double, _ z: Double) -> Double {
        let i = Int(floor(x)) + 317 * Int(floor(y)) + 7919 * Int(floor(z))
        let u = ease(x - floor(x)), v = ease(y - floor(y)), w = ease(z - floor(z))
        func row(_ n: Int) -> Double { value(n) * (1 - u) + value(n + 1) * u }
        func plane(_ n: Int) -> Double { row(n) * (1 - v) + row(n + 317) * v }
        return plane(i) * (1 - w) + plane(i + 7919) * w
    }

    private static func density(_ x: Double, _ y: Double, _ z: Double) -> Double {
        var d = y - 2.32 - 0.50 * cos(x * 1.21) - 0.42 * z * z
        var frequency = 1.55
        var amplitude = 1.26
        for _ in 0..<7 {
            d += (noise(x * frequency, y * frequency, z * frequency + 14) - 0.5) * amplitude
            if d < -amplitude * 0.56 { break }
            frequency *= 2.03
            amplitude *= 0.52
        }
        return d
    }

    private static func pixel(_ column: Int, _ row: Int, _ width: Int, _ height: Int) -> UInt32 {
        let u = Double(column) / Double(width), v = Double(row) / Double(height)
        let x = u * 4.7 + 3.05, y = v * 2.72
        let sky = SIMD3(11.0, 91.0, 169.0) + SIMD3(93.0, 102.0, 79.0) * (v * 0.92 + u * 0.08)
        let grain = value(row * width + column) - 0.5
        var light = SIMD3<Double>.zero
        var transmission = 1.0
        if v > 0.22 {
            for step in 0..<72 {
                let z = (Double(step) + grain) * 0.044 - 1.58
                let d = density(x, y, z)
                if d <= 0 { continue }
                let diffuse = ramp(d - density(x - 0.07, y - 0.12, z - 0.06), -0.045, 0.33)
                let cloud = SIMD3(160.0, 191.0, 222.0) + SIMD3(94.0, 63.0, 33.0) * diffuse
                let opacity = min(1, d * 1.55)
                light += cloud * (transmission * opacity)
                transmission *= 1 - opacity
                if transmission < 0.003 { break }
            }
        }
        let color = sky * transmission + light + grain
        func byte(_ n: Double) -> UInt32 { UInt32(min(255, max(0, n.rounded()))) }
        return 0xff000000 | (byte(color.x) << 16) | (byte(color.y) << 8) | byte(color.z)
    }

    static func draw(into context: CGContext) {
        let w = context.width, h = context.height
        // 每个工作单元独占一行。同步返回后，主线程才读取整张位图。
        nonisolated(unsafe) let pixels = context.data!.assumingMemoryBound(to: UInt32.self)
        DispatchQueue.concurrentPerform(iterations: h) { row in
            for column in 0..<w {
                pixels[row * w + column] = pixel(column, row, w, h)
            }
        }
    }
}

// MARK: - 菜单栏与系统指针

private struct Overlay: View {
    let scene: Scene
    let cursor: NSCursor

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 19) {
                Image(systemName: "apple.logo").font(.system(size: 15, weight: .medium))
                Text("Finder").font(.system(size: 13, weight: .bold))
                HStack(spacing: 19) {
                    ForEach(["File", "Edit", "View", "Go", "Window", "Help"], id: \.self) {
                        Text(verbatim: $0)
                    }
                }
                .opacity(scene.visibility)
            }
            .font(.system(size: 13, weight: .regular))
            .fixedSize()
            .frame(height: 32)
            .padding(.leading, 19)
            .shadow(color: .black.opacity(0.23), radius: 1, y: 0.6)

            Blink(progress: scene.blink)
                .shadow(color: .black.opacity(0.24), radius: 1, y: 0.6)
                .frame(width: 34, height: 24)
                .background(.white.opacity(0.23 * scene.highlight), in: Capsule())
                .position(x: Scene.eyeX, y: 16)

            Image(nsImage: cursor.image)
                .renderingMode(.original)
                .offset(x: scene.pointer.x - cursor.hotSpot.x, y: scene.pointer.y - cursor.hotSpot.y)
        }
        .foregroundStyle(.white)
        .frame(width: CGFloat(Scene.width), height: 160, alignment: .topLeading)
    }
}

// MARK: - 离屏渲染：缓存静态壁纸，只重绘上层

@main
private enum NemuDemo {
    @MainActor static func main() throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let width = Scene.width * Scene.scale, height = Scene.height * Scene.scale
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                                    | CGBitmapInfo.byteOrder32Little.rawValue)!
        Sky.draw(into: context)
        let length = height * context.bytesPerRow
        let background = Data(bytes: context.data!, count: length)
        let cursor = NSCursor.arrow
        for frame in 0..<(Scene.seconds * Scene.fps) {
            try autoreleasepool {
                let scene = Scene(time: Double(frame) / Double(Scene.fps))
                let renderer = ImageRenderer(content: Overlay(scene: scene, cursor: cursor))
                renderer.scale = CGFloat(Scene.scale)
                guard let image = renderer.cgImage else { throw CocoaError(.fileWriteUnknown) }
                background.copyBytes(to: context.data!.assumingMemoryBound(to: UInt8.self), count: length)
                context.draw(image, in: CGRect(x: 0, y: height - image.height, width: width, height: image.height))
                try FileHandle.standardOutput.write(contentsOf:
                    Data(bytesNoCopy: context.data!, count: length, deallocator: .none))
            }
        }
    }
}
