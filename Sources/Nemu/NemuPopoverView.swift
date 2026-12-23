/**
 * [INPUT]: 依赖 SwiftUI 与同模块的 NemuStyle、NemuViewModel、PhosphorIcon、ShortcutRecorderButton，以及 NemuCore 的状态模型。
 * [OUTPUT]: 对外提供 NemuPopoverView 纯 SwiftUI 右键设置弹窗界面。
 * [POS]: Nemu 的设置弹窗界面；采用 Hoopoe OKLCH 中性色表、13/12pt 两档字号、原生控件与 0.5pt 分隔线，无冗余复制命令与解释文案。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import NemuCore
import SwiftUI

// ============================================================================
// MARK: - 右键设置弹窗主视图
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
                    .foregroundStyle(NemuStyle.Colors.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
            hairlineDivider
            footerSection
        }
        .padding(.horizontal, NemuStyle.Space.xl)
        .padding(.vertical, NemuStyle.Space.lg)
        .frame(width: 268)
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
            PhosphorShape(glyph: viewModel.menuBarGlyph)
                .fill(statusIconColor, style: FillStyle(eoFill: true))
                .frame(width: 15, height: 15)

            Text("Nemu")
                .font(NemuStyle.brand)
                .foregroundStyle(NemuStyle.Colors.primaryText)

            Spacer()

            Text(statusLabel)
                .font(NemuStyle.smallMedium)
                .foregroundStyle(statusTextColor)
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

    private var statusTextColor: Color {
        switch viewModel.state {
        case .enabled:
            return NemuStyle.Colors.primaryText
        case .defaultVisible:
            return NemuStyle.Colors.secondaryText
        case .permissionRequired:
            return NemuStyle.Colors.warning
        case .unsupportedOS, .error:
            return NemuStyle.Colors.error
        }
    }

    private var statusIconColor: Color {
        switch viewModel.state {
        case .enabled:
            return NemuStyle.Colors.primary
        case .defaultVisible:
            return NemuStyle.Colors.secondaryText
        case .permissionRequired:
            return NemuStyle.Colors.warning
        case .unsupportedOS, .error:
            return NemuStyle.Colors.error
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 核心设置区（全原生控件）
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
                    .foregroundStyle(NemuStyle.Colors.primaryText)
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
                        .foregroundStyle(NemuStyle.Colors.primaryText)
                    Spacer()
                    ShortcutRecorderButton(
                        shortcut: viewModel.shortcut,
                        hasConflict: viewModel.hasShortcutConflict,
                        onRecordingChanged: { viewModel.setShortcutRecording($0) },
                        onShortcutCaptured: { viewModel.updateShortcut($0) },
                        onClear: { viewModel.clearShortcut() }
                    )
                    .frame(width: 112, height: 22)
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
                    .foregroundStyle(NemuStyle.Colors.primaryText)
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
                    .foregroundStyle(NemuStyle.Colors.primaryText)

                Text("授权后即可读写系统菜单栏配置。")
                    .font(NemuStyle.small)
                    .foregroundStyle(NemuStyle.Colors.secondaryText)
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
                .foregroundStyle(NemuStyle.Colors.secondaryText)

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
                .foregroundStyle(NemuStyle.Colors.primaryText)
            Text("当前版本为 macOS \(currentVersion)。")
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
        }
    }

    private func errorSection(message: String) -> some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.md) {
            Text("无法读取菜单栏配置")
                .font(NemuStyle.bodyMedium)
                .foregroundStyle(NemuStyle.Colors.primaryText)
            Text(message)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button("重试") {
                viewModel.refresh()
            }
            .controlSize(.small)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 底部操作栏（无多余复制命令）
    // ------------------------------------------------------------------------

    private var footerSection: some View {
        HStack {
            if viewModel.state.canToggle {
                Button("重载菜单栏") {
                    viewModel.reloadMenuBarAgent()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
                .disabled(viewModel.isBusy)
            } else if !viewModel.isDefaultShortcut {
                Button("恢复默认快捷键") {
                    viewModel.resetShortcutToDefault()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
            }

            Spacer()

            Button("退出") {
                viewModel.quit()
            }
            .buttonStyle(.plain)
            .font(NemuStyle.small)
            .foregroundStyle(NemuStyle.Colors.secondaryText)
            .keyboardShortcut("q", modifiers: .command)
        }
    }
}
