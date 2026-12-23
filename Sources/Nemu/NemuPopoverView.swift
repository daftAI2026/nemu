/**
 * [INPUT]: 依赖 SwiftUI 与同模块的 NemuViewModel、PhosphorIcon、ShortcutRecorderButton，以及 NemuCore 的状态模型。
 * [OUTPUT]: 对外提供 NemuPopoverView 纯 SwiftUI 菜单栏弹窗界面。
 * [POS]: Nemu 的主交互界面，负责展示当前状态、核心悬停隐藏开关、自定义全局快捷键录制、完全磁盘访问引导与快捷操作。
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
        VStack(alignment: .leading, spacing: 14) {
            headerSection
            Divider()
            contentSection
            Divider()
            shortcutSection
            if let notice = viewModel.notice {
                noticeBanner(notice)
            }
            Divider()
            footerSection
        }
        .padding(14)
        .frame(width: 304)
        .onAppear {
            viewModel.refresh()
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 顶部品牌与状态徽章
    // ------------------------------------------------------------------------

    private var headerSection: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(badgeAccentColor.opacity(0.14))
                    .frame(width: 30, height: 30)

                PhosphorShape(glyph: viewModel.menuBarGlyph)
                    .fill(badgeAccentColor, style: FillStyle(eoFill: true))
                    .frame(width: 17, height: 17)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("Nemu")
                    .font(.headline)
                Text("macOS 27 菜单栏悬停显示")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            statusPill
        }
    }

    private var statusPill: some View {
        Text(statusLabel)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(badgeAccentColor.opacity(0.14), in: Capsule())
            .foregroundStyle(badgeAccentColor)
    }

    private var statusLabel: String {
        switch viewModel.state {
        case .enabled:
            return "悬停隐藏"
        case .defaultVisible:
            return "始终显示"
        case .permissionRequired:
            return "需授权"
        case .unsupportedOS:
            return "需 macOS 27"
        case .error:
            return "异常"
        }
    }

    private var badgeAccentColor: Color {
        switch viewModel.state {
        case .enabled:
            return .indigo
        case .defaultVisible:
            return .secondary
        case .permissionRequired:
            return .orange
        case .unsupportedOS, .error:
            return .red
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 主体内容（按状态分流）
    // ------------------------------------------------------------------------

    @ViewBuilder
    private var contentSection: some View {
        switch viewModel.state {
        case .enabled, .defaultVisible:
            controlSection
        case .permissionRequired:
            permissionCard
        case let .unsupportedOS(currentVersion):
            unsupportedCard(currentVersion: currentVersion)
        case let .error(message):
            errorCard(message: message)
        }
    }

    private var controlSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: Binding(
                get: { viewModel.state.isHoverModeEnabled },
                set: { viewModel.setHoverMode($0) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("自动隐藏菜单栏图标")
                        .font(.subheadline.weight(.medium))
                    Text(
                        viewModel.state.isHoverModeEnabled
                            ? "指针移至屏幕顶部时显示菜单项"
                            : "恢复系统默认，图标保持常驻显示"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .disabled(viewModel.isBusy)

            Toggle("切换时自动重载 MenuBarAgent", isOn: $viewModel.autoReloadMenuBar)
                .toggleStyle(.checkbox)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Button {
                    viewModel.reloadMenuBarAgent()
                } label: {
                    Label("重载菜单栏", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .controlSize(.small)
                .disabled(viewModel.isBusy)

                Button {
                    viewModel.setHoverMode(false)
                } label: {
                    Text("恢复默认")
                        .frame(maxWidth: .infinity)
                }
                .controlSize(.small)
                .disabled(viewModel.isBusy || !viewModel.state.isHoverModeEnabled)
            }
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 全局快捷键自定义（零额外权限 + 冲突提醒）
    // ------------------------------------------------------------------------

    private var shortcutSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("全局切换快捷键")
                        .font(.caption.weight(.medium))
                    Text("点击按键框自定义，Esc 取消")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                ShortcutRecorderButton(
                    shortcut: viewModel.shortcut,
                    hasConflict: viewModel.hasShortcutConflict,
                    onRecordingChanged: { viewModel.setShortcutRecording($0) },
                    onShortcutCaptured: { viewModel.updateShortcut($0) },
                    onClear: { viewModel.clearShortcut() }
                )
            }

            if let warning = viewModel.shortcutWarning {
                Text(warning)
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            } else if !viewModel.isDefaultShortcut {
                Button("恢复默认 \(HotKeyShortcut.defaultToggle.displayString)") {
                    viewModel.resetShortcutToDefault()
                }
                .buttonStyle(.plain)
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
    }

    private var permissionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("需要「完全磁盘访问权限」")
                .font(.subheadline.weight(.semibold))

            Text("macOS 将 com.apple.MenuBar 放在受系统保护的容器内。在系统设置中允许 Nemu 后即可直接切换。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                viewModel.openFullDiskAccessSettings()
            } label: {
                Label("打开完全磁盘访问设置", systemImage: "lock.shield")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            HStack(spacing: 8) {
                Button("在访达中定位 Nemu") {
                    viewModel.revealAppInFinder()
                }
                .frame(maxWidth: .infinity)

                Button("重新检测") {
                    viewModel.refresh()
                }
                .frame(maxWidth: .infinity)
            }
            .controlSize(.small)
        }
        .padding(10)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func unsupportedCard(currentVersion: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("仅支持 macOS 27 及以上版本")
                .font(.subheadline.weight(.semibold))
            Text("当前系统版本为 macOS \(currentVersion)，未检测到 com.apple.MenuBar 容器。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func errorCard(message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("读取偏好时发生错误")
                .font(.subheadline.weight(.semibold))
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("重试") {
                viewModel.refresh()
            }
            .controlSize(.small)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func noticeBanner(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // ------------------------------------------------------------------------
    // MARK: 底部工具栏（登录启动 / 终端命令 / 退出）
    // ------------------------------------------------------------------------

    private var footerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: Binding(
                get: { viewModel.launchAtLoginEnabled },
                set: { viewModel.setLaunchAtLogin($0) }
            )) {
                Text("登录时自动启动")
                    .font(.caption)
            }
            .toggleStyle(.checkbox)

            HStack(spacing: 8) {
                Menu("复制终端命令") {
                    Button("复制启用命令（-bool true）") {
                        viewModel.copyTerminalCommand(enable: true)
                    }
                    Button("复制恢复默认命令（delete）") {
                        viewModel.copyTerminalCommand(enable: false)
                    }
                }
                .menuStyle(.borderlessButton)
                .font(.caption)
                .fixedSize()

                Spacer()

                Button("退出 Nemu") {
                    viewModel.quit()
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(.secondary)
                .keyboardShortcut("q", modifiers: .command)
            }
        }
    }
}
