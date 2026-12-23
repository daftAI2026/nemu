/**
 * [INPUT]: 依赖 AppKit、CUAPermissionKit（daftAI2026/cua-permission-kit）与 NemuCore 的 MenuBarHoverService。
 * [OUTPUT]: 对外提供 @MainActor 的 PermissionGuideCoordinator，驱动完全磁盘访问权限的交互式拖拽引导与授权自动检测。
 * [POS]: Nemu 的权限引导适配器；仅在向导处于 awaitingUser 时按秒轻检真实权限，完成后立即释放轮询，零后台常驻开销。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import CUAPermissionKit
import NemuCore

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

    private let service: MenuBarHoverService
    private let onAuthorized: @MainActor () -> Void

    private var presenter: PermissionPresenter?
    private var watchTask: Task<Void, Never>?

    init(
        service: MenuBarHoverService,
        onAuthorized: @escaping @MainActor () -> Void
    ) {
        self.service = service
        self.onAuthorized = onAuthorized
    }

    func presentIfNeeded() {
        guard !service.readState().canToggle else {
            onAuthorized()
            return
        }
        present()
    }

    func present() {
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
        watchTask?.cancel()
        watchTask = nil
        presenter?.close()
        presenter = nil
    }

    // ------------------------------------------------------------------------
    // MARK: 事件流转与真实权限轮询（仅引导期间存活）
    // ------------------------------------------------------------------------

    private func handle(_ event: PermissionEvent) {
        switch event {
        case .allow, .retry:
            openFullDiskAccessAndTrack()
        case .later, .close:
            close()
        }
    }

    private func openFullDiskAccessAndTrack() {
        let opened = NSWorkspace.shared.open(Self.modernFullDiskAccessURL)
            || NSWorkspace.shared.open(Self.legacyFullDiskAccessURL)
        guard opened else {
            presenter?.update(.error)
            return
        }

        presenter?.update(.awaitingUser)
        startAuthorizationWatch()
    }

    private func startAuthorizationWatch() {
        watchTask?.cancel()
        let service = self.service
        watchTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }

                let granted = await Task.detached(priority: .utility) {
                    service.readState().canToggle
                }.value

                guard !Task.isCancelled else { break }
                if granted {
                    await MainActor.run { [weak self] in
                        guard let self else { return }
                        self.watchTask = nil
                        self.presenter?.update(.granted)
                        self.onAuthorized()
                    }
                    break
                }
            }
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 本地化配置（完全磁盘访问权限）
    // ------------------------------------------------------------------------

    private func makeConfiguration() -> PermissionConfiguration {
        let appName = "Nemu"
        let permissionName = "完全磁盘访问权限"
        let completion = "然后开启开关".map(String.init).joined(separator: "\u{2060}")
        let spans: [(String, String)] = [
            ("将 ", "secondary"),
            (appName, "primary"),
            (" 拖到上方的“", "secondary"),
            (permissionName, "primary"),
            ("”列表中，\(completion)", "secondary"),
        ]
        let dragInstruction = spans.map(\.0).joined()
        let runs = spans.map { ["text": $0.0, "role": $0.1] }
        let runsJSON = (try? JSONSerialization.data(withJSONObject: runs))
            .flatMap { String(data: $0, encoding: .utf8) } ?? ""

        let localizedCopy: [String: String] = [
            "title": "允许访问权限",
            "body": "为 \(appName) 开启完全磁盘访问权限以读写系统菜单栏配置。",
            "permissionTitle": permissionName,
            "permissionDescription": "读写受保护的系统菜单栏偏好容器。",
            "repair": "前往授权",
            "later": "稍后",
            "back": "返回",
            "granted": "已授权",
            "addedTitle": "在系统设置中完成授权",
            "addedBody": "将 \(appName) 添加到\(permissionName)列表并开启。",
            "dragInstruction": dragInstruction,
            "dragInstructionRuns": runsJSON,
            "completeInSettings": "在系统设置中完成授权",
            "checking": "正在检测权限…",
            "repairing": "正在打开系统设置…",
            "openSettings": "打开系统设置",
            "errorTitle": "无法打开系统设置",
            "errorBody": "请手动前往系统设置开启\(permissionName)后重试。",
        ]

        let symbolConfig = NSImage.SymbolConfiguration(pointSize: 20, weight: .regular)
        let permissionIcon = NSImage(
            systemSymbolName: "lock.shield.fill",
            accessibilityDescription: permissionName
        )?.withSymbolConfiguration(symbolConfig)

        return PermissionConfiguration(
            applicationURL: Bundle.main.bundleURL,
            applicationName: appName,
            applicationIcon: NSApp.applicationIconImage,
            permissionIcon: permissionIcon,
            localizedCopy: localizedCopy,
            permissions: [.deviceControl],
            language: "zh-Hans"
        )
    }
}
