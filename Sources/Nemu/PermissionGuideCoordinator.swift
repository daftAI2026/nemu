/**
 * [INPUT]: 依赖 OSLog、AppKit、UniformTypeIdentifiers、CUAPermissionKit（daftAI2026/cua-permission-kit）、L10n 与 NemuCore 的 MenuBarHoverService。
 * [OUTPUT]: 首次允许时限域修复，再打开设置。仅向视图模型提交真实回读结果。
 * [POS]: Nemu 的权限引导适配器；仅在引导处于 awaitingUser 时按 0.5s 轻检真实权限，完成后立即释放定时器，零后台常驻开销。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import CUAPermissionKit
import NemuCore
import OSLog
import UniformTypeIdentifiers

// ============================================================================
// MARK: - CUA Permission Kit 授权引导协调器
// ============================================================================

@MainActor
final class PermissionGuideCoordinator {
    private static let modernFullDiskAccessURL = URL(
        string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles"
    )!
    private static let legacyFullDiskAccessURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    )!

    nonisolated private static let logger = Logger(subsystem: "com.daftai.nemu", category: "PermissionGuide")
    private let openSettings: @MainActor () -> Bool
    private var attemptedRepair = false
    private(set) var preparation: Task<Void, Never>?
    private let service: MenuBarHoverService
    private let onAuthorized: @MainActor (MenuBarHoverState) -> Void

    private var presenter: PermissionPresenter?
    private var watchTask: Task<Void, Never>?

    init(
        service: MenuBarHoverService,
        openSettings: @escaping @MainActor () -> Bool = PermissionGuideCoordinator.openSystemSettings,
        onAuthorized: @escaping @MainActor (MenuBarHoverState) -> Void
    ) {
        self.openSettings = openSettings
        self.service = service
        self.onAuthorized = onAuthorized
    }

    func presentIfNeeded() {
        let state = service.readState()
        if state.canToggle { onAuthorized(state) }
        else if state == .permissionRequired { present() }
    }

    private func present() {
        close()

        let configuration = makeConfiguration()
        presenter = PermissionPresenter(
            configuration: configuration,
            onEvent: { [weak self] event in
                self?.handle(event)
            },
            onError: { [weak self] _ in
                self?.close()
            }
        )

        if presenter?.present() != true {
            close()
        }
    }

    func close() {
        preparation?.cancel()
        preparation = nil
        watchTask?.cancel()
        watchTask = nil
        presenter?.close()
        presenter = nil
    }

    // ------------------------------------------------------------------------
    // MARK: 对齐 CUAPermissionDemo 的标准状态机流转（repairing -> awaitingUser -> granted / error）
    // ------------------------------------------------------------------------

    func handle(_ event: PermissionEvent) {
        switch event {
        case .allow, .retry:
            prepareAccess(for: event)
        case .later, .close:
            close()
        }
    }

    static func openSystemSettings() -> Bool {
        NSWorkspace.shared.open(modernFullDiskAccessURL) || NSWorkspace.shared.open(legacyFullDiskAccessURL)
    }

    // MARK: - 每次运行最多尝试一次。重试和等待期间不再撤销授权。

    private func prepareAccess(for event: PermissionEvent) {
        guard preparation == nil else { return }
        watchTask?.cancel()
        watchTask = nil
        presenter?.update(.repairing)
        let service = self.service
        let shouldRepair = event == .allow && !attemptedRepair
        preparation = Task { [weak self] in
            guard !Task.isCancelled else { return }
            if shouldRepair { self?.attemptedRepair = true }
            let state = await Task.detached(priority: .userInitiated) {
                guard shouldRepair else { return service.readState() }
                do {
                    let result = try service.resetDeniedAccess()
                    Self.logger.notice("Allow: scoped access preparation completed")
                    return result
                } catch {
                    Self.logger.error("Scoped reset failed; continuing with standard authorization")
                    return service.readState()
                }
            }.value
            guard !Task.isCancelled, let self else { return }
            self.preparation = nil
            if state.canToggle {
                self.finishAuthorization(state)
            } else if state == .permissionRequired, self.openSettings() {
                self.presenter?.update(.awaitingUser)
                Self.logger.notice("Waiting for Full Disk Access in Settings")
                self.startAuthorizationWatch()
            } else {
                self.presenter?.update(.error)
            }
        }
    }

    private func finishAuthorization(_ state: MenuBarHoverState) {
        Self.logger.notice("Menu preference read verified")
        presenter?.update(.granted)
        onAuthorized(state)
    }

    private func startAuthorizationWatch() {
        watchTask?.cancel()
        let service = self.service
        watchTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { break }

                let state = await Task.detached(priority: .utility) {
                    service.readState()
                }.value

                guard !Task.isCancelled, let self else { break }
                guard state.canToggle else { continue }
                self.watchTask = nil
                self.finishAuthorization(state)
                break
            }
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 系统原生完全磁盘访问图标 + CUA 官方双语文案
    // ------------------------------------------------------------------------

    private static func nativeFullDiskAccessIcon() -> NSImage? {
        if let type = UTType("com.apple.graphic-icon.internal-drive") {
            return NSWorkspace.shared.icon(for: type)
        }
        if let type = UTType("com.apple.graphic-icon.privacy") {
            return NSWorkspace.shared.icon(for: type)
        }
        return NSImage(systemSymbolName: "internaldrive.fill", accessibilityDescription: nil)
    }

    private func makeConfiguration() -> PermissionConfiguration {
        let appName = "Nemu"
        let isChinese = L10n.isChinese
        let permissionName = isChinese ? "完全磁盘访问权限" : "Full Disk Access"

        // 严格遵循 cua-permission-kit 原生片段格式与官方措辞
        let spans: [(String, String)]
        if isChinese {
            let completion = "然后开启对应权限".map(String.init).joined(separator: "\u{2060}")
            spans = [
                ("将 ", "secondary"),
                (appName, "primary"),
                (" 拖到上方的“", "secondary"),
                (permissionName, "primary"),
                ("”列表中，\(completion)", "secondary"),
            ]
        } else {
            spans = [
                ("Drag ", "secondary"),
                (appName, "primary"),
                (" to the list above to allow ", "secondary"),
                (permissionName, "primary"),
            ]
        }

        let dragInstruction = spans.map(\.0).joined()
        let runs = spans.map { ["text": $0.0, "role": $0.1] }
        let runsJSON = (try? JSONSerialization.data(withJSONObject: runs))
            .flatMap { String(data: $0, encoding: .utf8) } ?? ""

        let localizedCopy: [String: String]
        if isChinese {
            localizedCopy = [
                "title": "允许访问",
                "body": "选择允许 \(appName) 使用的权限。",
                "permissionTitle": permissionName,
                "permissionDescription": "检查并修复旧授权，以读写菜单栏设置。",
                "repair": "允许",
                "later": "跳过",
                "back": "返回",
                "granted": "已完成",
                "addedTitle": "在系统设置中完成",
                "addedBody": "将 \(appName) 添加到\(permissionName)列表中。",
                "dragInstruction": dragInstruction,
                "dragInstructionRuns": runsJSON,
                "completeInSettings": "在系统设置中完成",
                "checking": "正在检测…",
                "repairing": "正在检查旧授权…",
                "openSettings": "打开系统设置",
                "errorTitle": "权限不可用",
                "errorBody": "请在系统设置中检查权限后重试。",
            ]
        } else {
            localizedCopy = [
                "title": "Allow Access",
                "body": "Choose which access to allow for \(appName).",
                "permissionTitle": permissionName,
                "permissionDescription": "Check previous access to the menu bar setting.",
                "repair": "Allow",
                "later": "Skip",
                "back": "Back",
                "granted": "Allowed",
                "addedTitle": "Complete in System Settings",
                "addedBody": "Add \(appName) to the \(permissionName) list.",
                "dragInstruction": dragInstruction,
                "dragInstructionRuns": runsJSON,
                "completeInSettings": "Complete in System Settings",
                "checking": "Checking…",
                "repairing": "Checking previous access…",
                "openSettings": "Open System Settings",
                "errorTitle": "Permission Not Available",
                "errorBody": "Check access in System Settings, then try again.",
            ]
        }

        return PermissionConfiguration(
            applicationURL: Bundle.main.bundleURL,
            applicationName: appName,
            applicationIcon: NSApp.applicationIconImage,
            permissionIcon: Self.nativeFullDiskAccessIcon(),
            localizedCopy: localizedCopy,
            permissions: [.deviceControl],
            language: L10n.languageCode
        )
    }
}
