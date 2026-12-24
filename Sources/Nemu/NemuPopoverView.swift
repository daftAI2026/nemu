/**
 * [INPUT]: 依赖 SwiftUI 与同模块的 NemuStyle、NemuViewModel、ShortcutRecorderButton、L10n，以及 NemuCore 的状态模型。
 * [OUTPUT]: 展示菜单开关、快捷键与授权引导。仅访问被拒时提供二次确认的修复入口。
 * [POS]: Nemu 的设置弹窗界面；采用 Hoopoe OKLCH 中性色表、13/12pt 两档字号、原生控件与 0.5pt 分隔线；正常态去除冗余标题与状态复述，首行直达核心开关。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import NemuCore
import SwiftUI

// ============================================================================
// MARK: - 右键设置弹窗主视图
// ============================================================================

struct NemuPopoverView: View {
    @Bindable var viewModel: NemuViewModel
    @State private var confirmingReset = false

    var body: some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.lg) {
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
    // MARK: 核心设置区（首行直达开关，不复述应用名与开关状态）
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
                Text(L10n.hoverMenuBarToggle)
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
                    Text(L10n.shortcutLabel)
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
                    .frame(width: 104, height: 22)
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
                Text(L10n.launchAtLoginLabel)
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
                Text(L10n.permissionTitle)
                    .font(NemuStyle.bodyMedium)
                    .foregroundStyle(NemuStyle.Colors.primaryText)

                Text(L10n.permissionHint)
                    .font(NemuStyle.small)
                    .foregroundStyle(NemuStyle.Colors.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                viewModel.presentPermissionGuide()
            } label: {
                Text(L10n.startPermissionGuide)
                    .font(NemuStyle.smallMedium)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)

            HStack {
                Button(L10n.openSystemSettings) {
                    viewModel.openFullDiskAccessSettings()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)

                Spacer()

                Button(L10n.recheckPermission) {
                    viewModel.refresh()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.smallMedium)
                .foregroundStyle(NemuStyle.Colors.accent)
            }

            Button(L10n.repairAccess) { confirmingReset = true }
                .buttonStyle(.plain)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
                .alert(L10n.repairTitle, isPresented: $confirmingReset) {
                    Button(L10n.cancel, role: .cancel) {}
                    Button(L10n.confirmReset, role: .destructive) { viewModel.repairAccess() }
                } message: {
                    Text(L10n.repairDetail)
                }
        }
        .disabled(viewModel.isBusy)
    }

    private func unsupportedSection(currentVersion: String) -> some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.xs) {
            Text(L10n.unsupportedTitle)
                .font(NemuStyle.bodyMedium)
                .foregroundStyle(NemuStyle.Colors.primaryText)
            Text(L10n.unsupportedDetail(currentVersion))
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
        }
    }

    private func errorSection(message: String) -> some View {
        VStack(alignment: .leading, spacing: NemuStyle.Space.md) {
            Text(L10n.readErrorTitle)
                .font(NemuStyle.bodyMedium)
                .foregroundStyle(NemuStyle.Colors.primaryText)
            Text(message)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button(L10n.retry) {
                viewModel.refresh()
            }
            .controlSize(.small)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 底部操作栏
    // ------------------------------------------------------------------------

    private var footerSection: some View {
        HStack {
            if viewModel.state.canToggle {
                Button(L10n.reloadMenuBar) {
                    viewModel.reloadMenuBarAgent()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
                .disabled(viewModel.isBusy)
            } else if !viewModel.isDefaultShortcut {
                Button(L10n.resetDefaultShortcut) {
                    viewModel.resetShortcutToDefault()
                }
                .buttonStyle(.plain)
                .font(NemuStyle.small)
                .foregroundStyle(NemuStyle.Colors.secondaryText)
            }

            Spacer()

            Button(L10n.quitApp) {
                viewModel.quit()
            }
            .buttonStyle(.plain)
            .font(NemuStyle.small)
            .foregroundStyle(NemuStyle.Colors.secondaryText)
            .keyboardShortcut("q", modifiers: .command)
        }
    }
}
