/**
 * [INPUT]: 依赖 SwiftUI、AppKit 与 NemuCore 的 HotKeyShortcut。
 * [OUTPUT]: 对外提供 ShortcutRecorderButton（封装 macOS 原生 NSTextField roundedBezel 输入框 + 原生 xmark.circle.fill 清除按钮）。
 * [POS]: Nemu 的原生快捷键录制输入框，通过 AppKit 响应链直接接收键盘事件并展示原生焦点环，零事件监听器常驻。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import NemuCore
import SwiftUI

// ============================================================================
// MARK: - SwiftUI 桥接：原生快捷键输入框
// ============================================================================

struct ShortcutRecorderButton: NSViewRepresentable {
    let shortcut: HotKeyShortcut?
    let hasConflict: Bool
    let onRecordingChanged: (Bool) -> Void
    let onShortcutCaptured: (HotKeyShortcut) -> Void
    let onClear: () -> Void

    func makeNSView(context: Context) -> NativeShortcutFieldView {
        let view = NativeShortcutFieldView()
        view.onRecordingChanged = onRecordingChanged
        view.onShortcutCaptured = onShortcutCaptured
        view.onClear = onClear
        view.update(shortcut: shortcut, hasConflict: hasConflict)
        return view
    }

    func updateNSView(_ nsView: NativeShortcutFieldView, context: Context) {
        nsView.onRecordingChanged = onRecordingChanged
        nsView.onShortcutCaptured = onShortcutCaptured
        nsView.onClear = onClear
        nsView.update(shortcut: shortcut, hasConflict: hasConflict)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NativeShortcutFieldView, context: Context) -> CGSize? {
        CGSize(width: 104, height: 22)
    }
}

// ============================================================================
// MARK: - 原生 AppKit 输入框（NSTextField roundedBezel + 内置清除按钮）
// ============================================================================

@MainActor
final class NativeShortcutFieldView: NSView {
    var onRecordingChanged: ((Bool) -> Void)?
    var onShortcutCaptured: ((HotKeyShortcut) -> Void)?
    var onClear: (() -> Void)?

    private let textField = RecorderTextField()
    private let clearButton = NSButton()
    private var currentShortcut: HotKeyShortcut?
    private var hasConflict = false
    private var isRecording = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupControls()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: 104, height: 22)
    }

    func update(shortcut: HotKeyShortcut?, hasConflict: Bool) {
        self.currentShortcut = shortcut
        self.hasConflict = hasConflict
        syncAppearance()
    }

    // ------------------------------------------------------------------------
    // MARK: 原生控件装配
    // ------------------------------------------------------------------------

    private func setupControls() {
        textField.cell = PaddedRecorderTextFieldCell()
        textField.bezelStyle = .roundedBezel
        textField.isBezeled = true
        textField.isEditable = false
        textField.isSelectable = false
        textField.drawsBackground = true
        textField.focusRingType = .default
        textField.alignment = .center
        textField.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        textField.placeholderString = L10n.shortcutNotSet
        textField.translatesAutoresizingMaskIntoConstraints = false

        textField.onFocusChanged = { [weak self] focused in
            guard let self else { return }
            self.isRecording = focused
            self.onRecordingChanged?(focused)
            self.syncAppearance()
        }

        textField.onKeyEvent = { [weak self] event in
            self?.handleKeyDown(event) ?? false
        }

        clearButton.bezelStyle = .inline
        clearButton.isBordered = false
        clearButton.image = NSImage(
            systemSymbolName: "xmark.circle.fill",
            accessibilityDescription: L10n.shortcutClearHelp
        )
        clearButton.symbolConfiguration = .init(pointSize: 12, weight: .regular)
        clearButton.contentTintColor = .tertiaryLabelColor
        clearButton.target = self
        clearButton.action = #selector(handleClearClicked)
        clearButton.toolTip = L10n.shortcutClearHelp
        clearButton.translatesAutoresizingMaskIntoConstraints = false

        addSubview(textField)
        addSubview(clearButton)

        NSLayoutConstraint.activate([
            textField.leadingAnchor.constraint(equalTo: leadingAnchor),
            textField.trailingAnchor.constraint(equalTo: trailingAnchor),
            textField.topAnchor.constraint(equalTo: topAnchor),
            textField.bottomAnchor.constraint(equalTo: bottomAnchor),

            clearButton.trailingAnchor.constraint(equalTo: textField.trailingAnchor, constant: -4),
            clearButton.centerYAnchor.constraint(equalTo: textField.centerYAnchor),
            clearButton.widthAnchor.constraint(equalToConstant: 16),
            clearButton.heightAnchor.constraint(equalToConstant: 16),
        ])
    }

    private func syncAppearance() {
        let paddedCell = textField.cell as? PaddedRecorderTextFieldCell

        if isRecording {
            paddedCell?.trailingClearInset = 0
            textField.stringValue = ""
            textField.placeholderString = L10n.shortcutPressPrompt
            textField.textColor = .controlAccentColor
            clearButton.isHidden = true
            textField.needsDisplay = true
            return
        }

        textField.placeholderString = L10n.shortcutNotSet
        if let shortcut = currentShortcut {
            paddedCell?.trailingClearInset = 18
            textField.stringValue = shortcut.displayString
            textField.textColor = hasConflict ? .systemOrange : .labelColor
            clearButton.isHidden = false
        } else {
            paddedCell?.trailingClearInset = 0
            textField.stringValue = ""
            textField.textColor = .labelColor
            clearButton.isHidden = true
        }
        textField.needsDisplay = true
    }

    @objc private func handleClearClicked() {
        window?.makeFirstResponder(nil)
        onClear?()
    }

    private func handleKeyDown(_ event: NSEvent) -> Bool {
        // Esc 取消录制
        if event.keyCode == 53 {
            window?.makeFirstResponder(nil)
            return true
        }

        let cleanFlags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let modifiers = Self.convertModifiers(cleanFlags)

        // 单独 Delete / Backspace 清除快捷键
        if (event.keyCode == 51 || event.keyCode == 117), modifiers.isEmpty {
            window?.makeFirstResponder(nil)
            onClear?()
            return true
        }

        let captured = HotKeyShortcut(keyCode: UInt32(event.keyCode), modifiers: modifiers)
        window?.makeFirstResponder(nil)
        onShortcutCaptured?(captured)
        return true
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

// ============================================================================
// MARK: - 光学居中 Cell（为右侧原生清除按钮预留平衡内边距）
// ============================================================================

private final class PaddedRecorderTextFieldCell: NSTextFieldCell {
    var trailingClearInset: CGFloat = 0

    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        var adjusted = super.drawingRect(forBounds: rect)
        if trailingClearInset > 0 {
            adjusted.size.width = max(0, adjusted.size.width - trailingClearInset)
            adjusted.origin.x += 2
        }
        return adjusted
    }
}

// ============================================================================
// MARK: - 可获焦录键的原生 NSTextField 子类
// ============================================================================

@MainActor
private final class RecorderTextField: NSTextField {
    var onFocusChanged: ((Bool) -> Void)?
    var onKeyEvent: ((NSEvent) -> Bool)?

    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) {
        if window?.firstResponder === self {
            window?.makeFirstResponder(nil)
        } else {
            window?.makeFirstResponder(self)
        }
    }

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted {
            onFocusChanged?(true)
        }
        return accepted
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned {
            onFocusChanged?(false)
        }
        return resigned
    }

    override func keyDown(with event: NSEvent) {
        if onKeyEvent?(event) == true {
            return
        }
        super.keyDown(with: event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard window?.firstResponder === self else {
            return super.performKeyEquivalent(with: event)
        }
        if onKeyEvent?(event) == true {
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
