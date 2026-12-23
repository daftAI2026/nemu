/**
 * [INPUT]: 依赖 SwiftUI 与 AppKit，内嵌 Phosphor Icons（MIT 协议）官方 eye-closed-bold 与 eye-bold 矢量路径。
 * [OUTPUT]: 对外提供 PhosphorGlyph、PhosphorShape 与 PhosphorMenuBarImage 模板图标渲染器。
 * [POS]: Veil 的纯矢量图标层，确保菜单栏图标与 Icon Composer 应用图标共享同一 Phosphor 视觉语言。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import SwiftUI

// ============================================================================
// MARK: - Phosphor 官方矢量路径（256×256 viewBox，MIT License）
// ============================================================================

enum PhosphorGlyph {
    case eyeClosedBold
    case eyeBold

    /// 来自 phosphor-icons/core 官方仓库的原始 SVG path d 字符串
    var svgPathData: String {
        switch self {
        case .eyeClosedBold:
            return "M234.42,162A12,12,0,1,1,213.58,174l-16.86-29.5a127.19,127.19,0,0,1-30.17,13.86L171.84,190a12,12,0,0,1-9.87,13.8,11.22,11.22,0,0,1-2,.17,12,12,0,0,1-11.82-10L143,163.17a136.5,136.5,0,0,1-30.06,0L107.84,194A12,12,0,0,1,96,204a11.22,11.22,0,0,1-2-.17A12,12,0,0,1,84.16,190l5.29-31.72a127.19,127.19,0,0,1-30.17-13.86L42.42,174A12,12,0,1,1,21.58,162L40,129.85a159.73,159.73,0,0,1-17.31-18.31A12,12,0,0,1,41.34,96.46C57.38,116.32,85.44,140,128,140s70.62-23.68,86.66-43.54a12,12,0,0,1,18.67,15.08A159.73,159.73,0,0,1,216,129.85Z"
        case .eyeBold:
            return "M251,123.13c-.37-.81-9.13-20.26-28.48-39.61C196.63,57.67,164,44,128,44S59.37,57.67,33.51,83.52C14.16,102.87,5.4,122.32,5,123.13a12.08,12.08,0,0,0,0,9.75c.37.82,9.13,20.26,28.49,39.61C59.37,198.34,92,212,128,212s68.63-13.66,94.48-39.51c19.36-19.35,28.12-38.79,28.49-39.61A12.08,12.08,0,0,0,251,123.13Zm-46.06,33C183.47,177.27,157.59,188,128,188s-55.47-10.73-76.91-31.88A130.36,130.36,0,0,1,29.52,128,130.45,130.45,0,0,1,51.09,99.89C72.54,78.73,98.41,68,128,68s55.46,10.73,76.91,31.89A130.36,130.36,0,0,1,226.48,128,130.45,130.45,0,0,1,204.91,156.12ZM128,84a44,44,0,1,0,44,44A44.05,44.05,0,0,0,128,84Zm0,64a20,20,0,1,1,20-20A20,20,0,0,1,128,148Z"
        }
    }

    var cgPath: CGPath {
        switch self {
        case .eyeClosedBold:
            return Self.eyeClosedBoldPath.raw
        case .eyeBold:
            return Self.eyeBoldPath.raw
        }
    }

    /// SVGPathParser.parse 返回不可变拷贝，按只读缓存安全跨并发域共享
    private struct ImmutableCGPath: @unchecked Sendable {
        let raw: CGPath
    }

    private static let eyeClosedBoldPath = ImmutableCGPath(
        raw: SVGPathParser.parse(PhosphorGlyph.eyeClosedBold.svgPathData)
    )
    private static let eyeBoldPath = ImmutableCGPath(
        raw: SVGPathParser.parse(PhosphorGlyph.eyeBold.svgPathData)
    )
}

// ============================================================================
// MARK: - SwiftUI Shape 与菜单栏模板图标
// ============================================================================

struct PhosphorShape: Shape {
    let glyph: PhosphorGlyph

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 256.0
        let dx = rect.midX - 128.0 * scale
        let dy = rect.midY - 128.0 * scale
        var transform = CGAffineTransform(translationX: dx, y: dy).scaledBy(x: scale, y: scale)
        if let transformed = glyph.cgPath.copy(using: &transform) {
            return Path(transformed)
        }
        return Path()
    }
}

@MainActor
enum PhosphorMenuBarImage {
    private static let eyeClosedActive = renderTemplateImage(for: .eyeClosedBold, dimmed: false)
    private static let eyeOpenDefault = renderTemplateImage(for: .eyeBold, dimmed: false)
    private static let eyeClosedDimmed = renderTemplateImage(for: .eyeClosedBold, dimmed: true)

    /// 返回缓存的 Retina 模板图标（18×18pt），避免 SwiftUI 重绘时重复分配
    static func image(for glyph: PhosphorGlyph, dimmed: Bool = false) -> NSImage {
        if dimmed { return eyeClosedDimmed }
        switch glyph {
        case .eyeClosedBold:
            return eyeClosedActive
        case .eyeBold:
            return eyeOpenDefault
        }
    }

    private static func renderTemplateImage(for glyph: PhosphorGlyph, dimmed: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: true) { bounds in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let inset: CGFloat = 1.0
            let drawRect = bounds.insetBy(dx: inset, dy: inset)
            let scale = min(drawRect.width, drawRect.height) / 256.0
            let dx = drawRect.midX - 128.0 * scale
            let dy = drawRect.midY - 128.0 * scale

            ctx.saveGState()
            ctx.translateBy(x: dx, y: dy)
            ctx.scaleBy(x: scale, y: scale)
            ctx.addPath(glyph.cgPath)
            ctx.setFillColor(NSColor.black.withAlphaComponent(dimmed ? 0.55 : 1.0).cgColor)
            ctx.fillPath(using: .evenOdd)
            ctx.restoreGState()
            return true
        }
        image.isTemplate = true
        return image
    }
}

// ============================================================================
// MARK: - 极简 SVG 路径解析器（支持 M/L/H/V/C/S/A/Z 及相对命令）
// ============================================================================

private enum SVGPathParser {
    static func parse(_ d: String) -> CGPath {
        let path = CGMutablePath()
        var scanner = Scanner(d)
        var current = CGPoint.zero
        var subpathStart = CGPoint.zero
        var lastControl = CGPoint.zero
        var lastCommand: Character = " "

        while let cmd = scanner.nextCommand(defaultingTo: lastCommand) {
            let isRelative = cmd.isLowercase
            switch cmd.uppercased() {
            case "M":
                guard let x = scanner.nextDouble(), let y = scanner.nextDouble() else { break }
                let target = isRelative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.move(to: target)
                current = target
                subpathStart = target
                lastControl = target
                // SVG 规范：M 后续坐标隐式视为 L
                lastCommand = isRelative ? "l" : "L"

            case "L":
                guard let x = scanner.nextDouble(), let y = scanner.nextDouble() else { break }
                let target = isRelative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addLine(to: target)
                current = target
                lastControl = target
                lastCommand = cmd

            case "H":
                guard let x = scanner.nextDouble() else { break }
                let target = CGPoint(x: isRelative ? current.x + x : x, y: current.y)
                path.addLine(to: target)
                current = target
                lastControl = target
                lastCommand = cmd

            case "V":
                guard let y = scanner.nextDouble() else { break }
                let target = CGPoint(x: current.x, y: isRelative ? current.y + y : y)
                path.addLine(to: target)
                current = target
                lastControl = target
                lastCommand = cmd

            case "C":
                guard let x1 = scanner.nextDouble(), let y1 = scanner.nextDouble(),
                      let x2 = scanner.nextDouble(), let y2 = scanner.nextDouble(),
                      let x = scanner.nextDouble(), let y = scanner.nextDouble()
                else { break }
                let c1 = isRelative ? CGPoint(x: current.x + x1, y: current.y + y1) : CGPoint(x: x1, y: y1)
                let c2 = isRelative ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let end = isRelative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: end, control1: c1, control2: c2)
                current = end
                lastControl = c2
                lastCommand = cmd

            case "S":
                guard let x2 = scanner.nextDouble(), let y2 = scanner.nextDouble(),
                      let x = scanner.nextDouble(), let y = scanner.nextDouble()
                else { break }
                let prevUpper = lastCommand.uppercased()
                let c1: CGPoint
                if prevUpper == "C" || prevUpper == "S" {
                    c1 = CGPoint(x: 2 * current.x - lastControl.x, y: 2 * current.y - lastControl.y)
                } else {
                    c1 = current
                }
                let c2 = isRelative ? CGPoint(x: current.x + x2, y: current.y + y2) : CGPoint(x: x2, y: y2)
                let end = isRelative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                path.addCurve(to: end, control1: c1, control2: c2)
                current = end
                lastControl = c2
                lastCommand = cmd

            case "A":
                guard let rx = scanner.nextDouble(), let ry = scanner.nextDouble(),
                      let rotation = scanner.nextDouble(),
                      let largeArc = scanner.nextFlag(), let sweep = scanner.nextFlag(),
                      let x = scanner.nextDouble(), let y = scanner.nextDouble()
                else { break }
                let end = isRelative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
                addSVGArc(
                    to: path,
                    from: current,
                    to: end,
                    rx: abs(rx),
                    ry: abs(ry),
                    xAxisRotationDegrees: rotation,
                    largeArc: largeArc,
                    sweep: sweep
                )
                current = end
                lastControl = end
                lastCommand = cmd

            case "Z":
                path.closeSubpath()
                current = subpathStart
                lastControl = subpathStart
                lastCommand = cmd

            default:
                break
            }
        }
        return path.copy() ?? path
    }

    /// W3C SVG 1.1 F.6.5 椭圆弧转三次贝塞尔曲线标准实现
    private static func addSVGArc(
        to path: CGMutablePath,
        from p1: CGPoint,
        to p2: CGPoint,
        rx initialRx: Double,
        ry initialRy: Double,
        xAxisRotationDegrees: Double,
        largeArc: Bool,
        sweep: Bool
    ) {
        if p1 == p2 { return }
        if initialRx == 0 || initialRy == 0 {
            path.addLine(to: p2)
            return
        }

        let phi = xAxisRotationDegrees * .pi / 180.0
        let cosPhi = cos(phi)
        let sinPhi = sin(phi)

        let dx2 = (p1.x - p2.x) / 2.0
        let dy2 = (p1.y - p2.y) / 2.0
        let x1p = cosPhi * dx2 + sinPhi * dy2
        let y1p = -sinPhi * dx2 + cosPhi * dy2

        var rx = initialRx
        var ry = initialRy
        let lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry)
        if lambda > 1.0 {
            let root = sqrt(lambda)
            rx *= root
            ry *= root
        }

        let rxSq = rx * rx
        let rySq = ry * ry
        let x1pSq = x1p * x1p
        let y1pSq = y1p * y1p

        let num = max(0.0, rxSq * rySq - rxSq * y1pSq - rySq * x1pSq)
        let den = rxSq * y1pSq + rySq * x1pSq
        let factor = (largeArc == sweep ? -1.0 : 1.0) * sqrt(num / den)

        let cxp = factor * (rx * y1p / ry)
        let cyp = factor * (-ry * x1p / rx)

        let cx = cosPhi * cxp - sinPhi * cyp + (p1.x + p2.x) / 2.0
        let cy = sinPhi * cxp + cosPhi * cyp + (p1.y + p2.y) / 2.0

        func angleBetween(_ u: (Double, Double), _ v: (Double, Double)) -> Double {
            let dot = u.0 * v.0 + u.1 * v.1
            let len = hypot(u.0, u.1) * hypot(v.0, v.1)
            let clamped = max(-1.0, min(1.0, dot / len))
            let sign = (u.0 * v.1 - u.1 * v.0) < 0 ? -1.0 : 1.0
            return sign * acos(clamped)
        }

        let ux = (x1p - cxp) / rx
        let uy = (y1p - cyp) / ry
        let vx = (-x1p - cxp) / rx
        let vy = (-y1p - cyp) / ry

        let theta1 = angleBetween((1, 0), (ux, uy))
        var deltaTheta = angleBetween((ux, uy), (vx, vy))
        if !sweep && deltaTheta > 0 {
            deltaTheta -= 2.0 * .pi
        } else if sweep && deltaTheta < 0 {
            deltaTheta += 2.0 * .pi
        }

        let segments = max(1, Int(ceil(abs(deltaTheta) / (.pi / 2.0))))
        let delta = deltaTheta / Double(segments)
        let alpha = (4.0 / 3.0) * tan(delta / 4.0)

        func mapPoint(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(
                x: cx + cosPhi * (rx * x) - sinPhi * (ry * y),
                y: cy + sinPhi * (rx * x) + cosPhi * (ry * y)
            )
        }

        var t = theta1
        for _ in 0 ..< segments {
            let t2 = t + delta
            let cosT1 = cos(t), sinT1 = sin(t)
            let cosT2 = cos(t2), sinT2 = sin(t2)

            let c1 = mapPoint(cosT1 - alpha * sinT1, sinT1 + alpha * cosT1)
            let c2 = mapPoint(cosT2 + alpha * sinT2, sinT2 - alpha * cosT2)
            let end = mapPoint(cosT2, sinT2)
            path.addCurve(to: end, control1: c1, control2: c2)
            t = t2
        }
    }

    private struct Scanner {
        private let chars: [Character]
        private var index = 0

        init(_ text: String) {
            self.chars = Array(text)
        }

        private mutating func skipSeparators() {
            while index < chars.count {
                let c = chars[index]
                if c == " " || c == "," || c == "\n" || c == "\t" || c == "\r" {
                    index += 1
                } else {
                    break
                }
            }
        }

        mutating func nextCommand(defaultingTo previous: Character) -> Character? {
            skipSeparators()
            guard index < chars.count else { return nil }
            let c = chars[index]
            if c.isLetter {
                index += 1
                return c
            }
            return previous == " " ? nil : previous
        }

        mutating func nextFlag() -> Bool? {
            skipSeparators()
            guard index < chars.count else { return nil }
            let c = chars[index]
            if c == "0" {
                index += 1
                return false
            }
            if c == "1" {
                index += 1
                return true
            }
            return nil
        }

        mutating func nextDouble() -> Double? {
            skipSeparators()
            guard index < chars.count else { return nil }
            let start = index
            if chars[index] == "+" || chars[index] == "-" {
                index += 1
            }
            var seenDot = false
            while index < chars.count {
                let c = chars[index]
                if c.isNumber {
                    index += 1
                } else if c == "." && !seenDot {
                    seenDot = true
                    index += 1
                } else if (c == "e" || c == "E") && index > start {
                    index += 1
                    if index < chars.count && (chars[index] == "+" || chars[index] == "-") {
                        index += 1
                    }
                } else {
                    break
                }
            }
            guard index > start else { return nil }
            return Double(String(chars[start ..< index]))
        }
    }
}
