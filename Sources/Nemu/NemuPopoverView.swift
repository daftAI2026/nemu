/**
 * [INPUT]: 依赖 SwiftUI 与同模块的 NemuStyle、NemuViewModel、PhosphorIcon、ShortcutRecorderButton，以及 NemuCore 的状态模型。
 * [OUTPUT]: 对外提供 NemuPopoverView 纯 SwiftUI 菜单栏弹窗界面。
 * [POS]: Nemu 的主交互界面；复用 NemuStyle 语义 token，保持 13/12pt 两档字号、0.5pt 分隔线、光学对齐与低决策密度布局。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import NemuCore
import SwiftUI

// ============================================================================
// MARK: - 菜单栏弹窗主视图
// ============================================================================

struct NemuPopoverView: View {
    @Bindable var viewModel: NemuViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.lg) {
            headerSection
            hairlineDivider
            primarySection
            if let notice = viewModel.notice {
                Text(notice)
                    .font(NemuStyle.small)
                    .foregroundStyle(NemuStyle.Colors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
            hairlineDivider
            footerSection
        }
        .padding(.horizontal, NemuStyle.Space.xl)
        .padding(.vertical, NemuStyle.Space.lg)
        .frame(width: 272)
        .animation(NemuStyle.transition, value: viewModel.notice)
        .animation(NemuStyle.transition, value: viewModel.shortcutWarning)
        .onAppear {
            viewModel.refresh()
        }
    }

    private var hairlineDivider: some View {
        Rectangle()
            .fill(NemuStyle.Colors.separator)
            .frame(height: NemuStyle.hairlineWidth)
    }

    // ------------------------------------------------------------------------
    // MARK: 顶部标识与状态
    // ------------------------------------------------------------------------

    private var headerSection: some View {
        HStack(spacing: NemuStyle.Space.md) {
            ZStack {
                RoundedRectangle(cornerRadius: NemuStyle.Radius.small, style: .continuous)
                    .fill(iconBackdropColor)
                    .frame(width: NemuStyle.Space.xxl, height: NemuStyle.Space.xxl)
                    .overlay(
                        RoundedRectangle(cornerRadius: NemuStyle.Radius.small, style: .continuous)
                            .strokeBorder(NemuStyle.Colors.separator, lineWidth: NemuStyle.hairlineWidth)
                    )

                // eye-closed 睫毛向下延展，微调 -1pt 实现光学居中
                PhosphorShape(glyph: viewModel.menuBarGlyph)
                    .fill(iconForegroundColor, style: FillStyle(eoFill: true))
                    .frame(width: 14, height: 14)
                    .offset(y: viewModel.menuBarGlyph == .eyeClosedBold ? -1 : 0)
            }

            Text("Nemu")
                .font(NemuStyle.brand)
                .foregroundStyle(NemuStyle.Colors.label)

            Spacer()

            Text(statusLabel)
                .font(NemuStyle.smallMedium)
                .foregroundStyle(statusColor)
        }
    }

    private var statusLabel: String {
        switch viewModel.state {
        case .enabled:
            return "已开启"
        case .defaultVisible:
            return "已关闭"
        case .permissionRequired:
            return "需授权"
        case .unsupportedOS:
            return "不支持"
        case .error:
            return "异常"
        }
    }

    private var statusColor: Color {
        switch viewModel.state {
        case .enabled:
            return NemuStyle.Colors.accent
        case .defaultVisible:
            return NemuStyle.Colors.secondaryLabel
        case .permissionRequired:
            return NemuStyle.Colors.warning
        case .unsupportedOS, .error:
            return NemuStyle.Colors.error
        }
    }

    private var iconForegroundColor: Color {
        switch viewModel.state {
        case .enabled:
            return NemuStyle.Colors.accent
        case .defaultVisible:
            return NemuStyle.Colors.label
        case .permissionRequired:
            return NemuStyle.Colors.warning
        case .unsupportedOS, .error:
            return NemuStyle.Colors.error
        }
    }

    private var iconBackdropColor: Color {
        switch viewModel.state {
        case .enabled:
            return NemuStyle.Colors.accentFill
        case .defaultVisible:
            return NemuStyle.Colors.subtleFill
        case .permissionRequired:
            return NemuStyle.Colors.warningFill
        case .unsupportedOS, .error:
            return NemuStyle.Colors.errorFill
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 核心功能区（按优先级编排）
    // ------------------------------------------------------------------------

    @ViewBuilder
    private var primarySection: some View {
        switch viewModel.state {
        case .enabled, .defaultVisible:
            settingsListSection
        case .permissionRequired:
            permissionSection
        case let .unsupportedOS(currentVersion):
            unsupportedSection(currentVersion: currentVersion)
        case let .error(message):
            errorSection(message: message)
        }
    }

    private var settingsListSection: some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.md) {
            HStack {
                Text("悬停显示菜单栏")
                    .font(NemuStyle.bodyMedium)
                    .foregroundStyle(NemuStyle.Colors.label)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { viewModel.state.isHoverModeEnabled },
                    set: { viewModel.setHoverMode($0) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(viewModel.isBusy)
            }
            .frame(minHeight: NemuStyle.Space.xxl)

            VStack(alignment: .leading, spacing: NemuStyle.Space.sm) {
                HStack {
                    Text("快捷键")
                        .font(NemuStyle.body)
                        .foregroundStyle(NemuStyle.Colors.label)
                    Spacer()
                    ShortcutRecorderButton(
                        shortcut: viewModel.shortcut,
                        hasConflict: viewModel.hasShortcutConflict,
                        onRecordingChanged: { viewModel.setShortcutRecording($0) },
                        onShortcutCaptured: { viewModel.updateShortcut($0) },
                        onClear: { viewModel.clearShortcut() }
                    )
                }
                .frame(minHeight: NemuStyle.Space.xxl)

                if let warning = viewModel.shortcutWarning {
                    Text(warning)
                        .font(NemuStyle.small)
                        .foregroundStyle(NemuStyle.Colors.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack {
                Text("登录时启动")
                    .font(NemuStyle.body)
                    .foregroundStyle(NemuStyle.Colors.label)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { viewModel.launchAtLoginEnabled },
                    set: { viewModel.setLaunchAtLogin($0) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
            }
            .frame(minHeight: NemuStyle.Space.xxl)
        }
    }

    private var permissionSection: some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.lg) {
            VStack(alignment: .leading, spacing: NemuStyle.Space.xs) {
                Text("需要完全磁盘访问权限")
                    .font(NemuStyle.bodyMedium)
                    .foregroundStyle(NemuStyle.Colors.label)

                Text("授权后即可读写系统菜单栏配置。")
                    .font(NemuStyle.small)
                    .foregroundStyle(NemuStyle.Colors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                viewModel.openFullDiskAccessSettings()
            } label: {
                Text("前往系统设置")
                    .font(NemuStyle.smallMedium)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)

            HStack {
                Button("在访达中显示") {
                    viewModel.revealAppInFinder()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryLabel)

                Spacer()

                Button("重新检测") {
                    viewModel.refresh()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.smallMedium)
                .foregroundStyle(NemuStyle.Colors.accent)
            }
        }
    }

    private func unsupportedSection(currentVersion: String) -> some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.xs) {
            Text("需要 macOS 27 及以上版本")
                .font(NemuStyle.bodyMedium)
                .foregroundStyle(NemuStyle.Colors.label)
            Text("当前版本为 macOS \(currentVersion)。")
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryLabel)
        }
    }

    private func errorSection(message: String) -> some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.md) {
            Text("无法读取菜单栏配置")
                .font(NemuStyle.bodyMedium)
                .foregroundStyle(NemuStyle.Colors.label)
            Text(message)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
            Button("重试") {
                viewModel.refresh()
            }
            .controlSize(.small)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 底部低频操作与退出
    // ------------------------------------------------------------------------

    private var footerSection: some View {
        HStack {
            Menu {
                if viewModel.state.canToggle {
                    Button("重载菜单栏") {
                        viewModel.reloadMenuBarAgent()
                    }
                }
                if !viewModel.isDefaultShortcut {
                    Button("恢复默认快捷键（\(HotKeyShortcut.defaultToggle.displayString)）") {
                        viewModel.resetShortcutToDefault()
                    }
                }
                Divider()
                Button("复制启用命令") {
                    viewModel.copyTerminalCommand(enable: true)
                }
                Button("复制恢复命令") {
                    viewModel.copyTerminalCommand(enable: false)
                }
            } label: {
                Text("更多")
                    .font(NemuStyle.small)
                    .foregroundStyle(NemuStyle.Colors.secondaryLabel)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Spacer()

            Button("退出") {
                viewModel.quit()
            }
            .buttonStyle(.plain)
            .font(NemuStyle.small)
            .foregroundStyle(NemuStyle.Colors.secondaryLabel)
            .keyboardShortcut("q", modifiers: .command)
        }
    }
}
