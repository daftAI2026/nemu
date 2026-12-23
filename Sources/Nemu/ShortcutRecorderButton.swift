/**
 * [INPUT]: 依赖 SwiftUI、AppKit、NemuCore 的 HotKeyShortcut 与 NemuStyle 视觉 token。
 * [OUTPUT]: 对外提供 ShortcutRecorderButton 纯 SwiftUI 内联快捷键录制控件。
 * [POS]: Nemu 弹窗中的自定义快捷键录入器；仅在录制态临时挂载本地按键监听，结束即卸载，空闲零开销。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import NemuCore
import SwiftUI

// ============================================================================
// MARK: - 内联快捷键录制控件
// ============================================================================

struct ShortcutRecorderButton: View {
    let shortcut: HotKeyShortcut?
    let hasConflict: Bool
    let onRecordingChanged: (Bool) -> Void
    let onShortcutCaptured: (HotKeyShortcut) -> Void
    let onClear: () -> Void

    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: NemuStyle.Space.sm) {
            Button {
                if isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            } label: {
                Text(buttonLabel)
                    .font(NemuStyle.keycap)
                    .foregroundStyle(labelColor)
                    .padding(.horizontal, NemuStyle.Space.md)
                    .frame(height: NemuStyle.Space.xxl)
                    .background(backgroundFill, in: RoundedRectangle(cornerRadius: NemuStyle.Radius.small, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: NemuStyle.Radius.small, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: NemuStyle.hairlineWidth)
                    )
            }
            .buttonStyle(.plain)
            .animation(NemuStyle.transition, value: isRecording)

            if shortcut != nil && !isRecording {
                Button {
                    onClear()
                } label: {
                    Image(systemName: "xmark")
                        .font(NemuStyle.smallMedium)
                        .foregroundStyle(NemuStyle.Colors.tertiaryLabel)
                        .frame(width: NemuStyle.Space.xl, height: NemuStyle.Space.xxl)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("清除快捷键")
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 语义配色映射
    // ------------------------------------------------------------------------

    private var buttonLabel: String {
        if isRecording { return "请按快捷键" }
        return shortcut?.displayString ?? "未设置"
    }

    private var labelColor: Color {
        if isRecording { return NemuStyle.Colors.accent }
        if hasConflict { return NemuStyle.Colors.warning }
        return shortcut == nil ? NemuStyle.Colors.tertiaryLabel : NemuStyle.Colors.label
    }

    private var backgroundFill: Color {
        if isRecording { return NemuStyle.Colors.accentFill }
        if hasConflict { return NemuStyle.Colors.warningFill }
        return NemuStyle.Colors.subtleFill
    }

    private var borderColor: Color {
        if isRecording { return NemuStyle.Colors.accent }
        if hasConflict { return NemuStyle.Colors.warning }
        return NemuStyle.Colors.separator
    }

    // ------------------------------------------------------------------------
    // MARK: 临时本地按键监听（退出录制立刻释放）
    // ------------------------------------------------------------------------

    private func startRecording() {
        guard !isRecording else { return }
        isRecording = true
        onRecordingChanged(true)

        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Esc 取消录制
            if event.keyCode == 53 {
                stopRecording()
                return nil
            }

            // 单独按 Delete / Backspace 清除快捷键
            let cleanFlags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let modifiers = Self.convertModifiers(cleanFlags)
            if (event.keyCode == 51 || event.keyCode == 117), modifiers.isEmpty {
                stopRecording()
                onClear()
                return nil
            }

            let captured = HotKeyShortcut(keyCode: UInt32(event.keyCode), modifiers: modifiers)
            stopRecording()
            onShortcutCaptured(captured)
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        if isRecording {
            isRecording = false
            onRecordingChanged(false)
        }
    }

    private static func convertModifiers(_ flags: NSEvent.ModifierFlags) -> HotKeyModifiers {
        var result: HotKeyModifiers = []
        if flags.contains(.control) { result.insert(.control) }
        if flags.contains(.option) { result.insert(.option) }
        if flags.contains(.shift) { result.insert(.shift) }
        if flags.contains(.command) { result.insert(.command) }
        return result
    }
}
