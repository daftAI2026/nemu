/**
 * [INPUT]: 依赖 SwiftUI、AppKit 与 NemuCore 的 HotKeyShortcut。
 * [OUTPUT]: 对外提供 ShortcutRecorderButton 纯 SwiftUI 内联快捷键录制控件。
 * [POS]: Nemu 弹窗中的自定义快捷键录入器；仅在点击进入录制态时临时挂载本地按键监听器，结束即卸载，空闲零开销。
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
        HStack(spacing: 4) {
            Button {
                if isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            } label: {
                Text(buttonLabel)
                    .font(.caption.monospaced().weight(.medium))
                    .foregroundStyle(labelColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(backgroundFill, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            if shortcut != nil && !isRecording {
                Button {
                    onClear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .help("关闭全局快捷键")
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 视觉样式计算
    // ------------------------------------------------------------------------

    private var buttonLabel: String {
        if isRecording { return "按下组合键…" }
        return shortcut?.displayString ?? "未设置"
    }

    private var labelColor: Color {
        if isRecording { return .accentColor }
        if hasConflict { return .orange }
        return shortcut == nil ? .secondary : .primary
    }

    private var backgroundFill: Color {
        if isRecording { return .accentColor.opacity(0.14) }
        if hasConflict { return .orange.opacity(0.14) }
        return .secondary.opacity(0.12)
    }

    private var borderColor: Color {
        if isRecording { return .accentColor }
        if hasConflict { return .orange.opacity(0.6) }
        return .clear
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
