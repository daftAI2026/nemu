/**
 * [INPUT]: 依赖 Testing 框架与 NemuCore 的 MenuBarHoverService、CommandRunning、ContainerAccessChecking。
 * [OUTPUT]: 提供覆盖版本校验、TCC 权限区分与限域重置、defaults 读写/删除、布尔解析与 MenuBarAgent 重载的纯单元测试。
 * [POS]: NemuCoreTests 的核心行为契约验证集，不修改宿主机真实偏好。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation
import Testing
@testable import NemuCore

// ============================================================================
// MARK: - 测试替身（Mock Runner / Access Checker）
// ============================================================================

private final class StubCommandRunner: CommandRunning, @unchecked Sendable {
    struct Call: Equatable {
        let executablePath: String
        let arguments: [String]
    }

    private let lock = NSLock()
    private var responses: [CommandResult]
    private(set) var calls: [Call] = []

    init(responses: [CommandResult]) {
        self.responses = responses
    }

    func run(executablePath: String, arguments: [String]) throws -> CommandResult {
        lock.lock()
        defer { lock.unlock() }
        calls.append(Call(executablePath: executablePath, arguments: arguments))
        guard !responses.isEmpty else {
            return CommandResult(exitCode: 0, stdout: "", stderr: "")
        }
        return responses.removeFirst()
    }
}

private struct StubAccessChecker: ContainerAccessChecking {
    let status: ContainerAccessStatus
    func checkMenuBarContainerAccess() -> ContainerAccessStatus { status }
}

private let macOS27 = OperatingSystemVersion(majorVersion: 27, minorVersion: 2, patchVersion: 1)
private let macOS26 = OperatingSystemVersion(majorVersion: 26, minorVersion: 4, patchVersion: 0)

// ============================================================================
// MARK: - MenuBarHoverService 行为测试
// ============================================================================

@Suite("MenuBarHoverService")
struct MenuBarHoverServiceTests {
    @Test("低于 macOS 27 返回 unsupportedOS 且不调用 defaults")
    func rejectsOlderMacOS() {
        let runner = StubCommandRunner(responses: [])
        let service = MenuBarHoverService(
            commandRunner: runner,
            accessChecker: StubAccessChecker(status: .accessible),
            osVersionProvider: { macOS26 }
        )

        let state = service.readState()
        #expect(state == .unsupportedOS(currentVersion: "26.4"))
        #expect(runner.calls.isEmpty)
    }

    @Test("受保护容器无读权限时准确识别为 permissionRequired")
    func detectsMissingFullDiskAccess() {
        let runner = StubCommandRunner(responses: [])
        let service = MenuBarHoverService(
            commandRunner: runner,
            accessChecker: StubAccessChecker(status: .permissionDenied),
            osVersionProvider: { macOS27 }
        )

        #expect(service.readState() == .permissionRequired)
        #expect(runner.calls.isEmpty)
    }

    @Test("有权限且键值为 1 时识别为 enabled")
    func readsEnabledState() {
        let runner = StubCommandRunner(responses: [
            CommandResult(exitCode: 0, stdout: "1", stderr: ""),
        ])
        let service = MenuBarHoverService(
            commandRunner: runner,
            accessChecker: StubAccessChecker(status: .accessible),
            osVersionProvider: { macOS27 }
        )

        #expect(service.readState() == .enabled)
        #expect(runner.calls == [
            .init(
                executablePath: "/usr/bin/defaults",
                arguments: [
                    "-container", "com.apple.MenuBar",
                    "read", "com.apple.MenuBar",
                    "MenuBarShowMenuItemsOnHover",
                ]
            ),
        ])
    }

    @Test("有权限但键尚未设置时识别为 defaultVisible（覆盖 macOS 27 与旧版 defaults 文案）")
    func readsUnsetKeyAsDefaultVisible() {
        let messages = [
            "Error: Could not find key 'MenuBarShowMenuItemsOnHover' in domain 'com.apple.MenuBar'.",
            "The domain/default pair of (com.apple.MenuBar, MenuBarShowMenuItemsOnHover) does not exist",
        ]
        for stderr in messages {
            let runner = StubCommandRunner(responses: [
                CommandResult(exitCode: 1, stdout: "", stderr: stderr),
            ])
            let service = MenuBarHoverService(
                commandRunner: runner,
                accessChecker: StubAccessChecker(status: .accessible),
                osVersionProvider: { macOS27 }
            )
            #expect(service.readState() == .defaultVisible)
        }
    }

    @Test("开启悬停隐藏写入 -bool true 并回读验证")
    func enablesHoverModeAndVerifies() {
        let runner = StubCommandRunner(responses: [
            CommandResult(exitCode: 0, stdout: "", stderr: ""),
            CommandResult(exitCode: 0, stdout: "1", stderr: ""),
        ])
        let service = MenuBarHoverService(
            commandRunner: runner,
            accessChecker: StubAccessChecker(status: .accessible),
            osVersionProvider: { macOS27 }
        )

        #expect(service.setEnabled(true) == .enabled)
        #expect(runner.calls.count == 2)
        #expect(runner.calls[0].arguments == [
            "-container", "com.apple.MenuBar",
            "write", "com.apple.MenuBar",
            "MenuBarShowMenuItemsOnHover",
            "-bool", "true",
        ])
    }

    @Test("关闭悬停隐藏执行 delete 恢复默认；键已不存在也返回 defaultVisible")
    func disablesHoverModeViaDelete() {
        let runner = StubCommandRunner(responses: [
            CommandResult(exitCode: 1, stdout: "", stderr: "Error: Domain 'com.apple.MenuBar' not found."),
        ])
        let service = MenuBarHoverService(
            commandRunner: runner,
            accessChecker: StubAccessChecker(status: .accessible),
            osVersionProvider: { macOS27 }
        )

        #expect(service.setEnabled(false) == .defaultVisible)
        #expect(runner.calls[0].arguments == [
            "-container", "com.apple.MenuBar",
            "delete", "com.apple.MenuBar",
            "MenuBarShowMenuItemsOnHover",
        ])
    }

    @Test("写操作遭遇 cfprefsd 拒绝时回落到 permissionRequired")
    func detectsWriteRejectionAsPermissionRequired() {
        let runner = StubCommandRunner(responses: [
            CommandResult(exitCode: 1, stdout: "", stderr: "Error: Could not write domain com.apple.MenuBar; exiting"),
        ])
        let service = MenuBarHoverService(
            commandRunner: runner,
            accessChecker: StubAccessChecker(status: .accessible),
            osVersionProvider: { macOS27 }
        )

        #expect(service.setEnabled(true) == .permissionRequired)
    }

    // MARK: - 修复只撤销本应用的旧记录，不能把重置成功当成授权

    @Test("仅重置 Nemu 的完全磁盘访问权限。重置后仍须等待用户授权")
    func repairIsScopedAndDoesNotGrant() throws {
        let runner = StubCommandRunner(responses: [.init(exitCode: 0, stdout: "", stderr: "")])
        let service = MenuBarHoverService(
            commandRunner: runner, accessChecker: StubAccessChecker(status: .permissionDenied),
            osVersionProvider: { macOS27 }
        )
        #expect(try service.resetDeniedAccess() == .permissionRequired)
        #expect(runner.calls == [
            .init(executablePath: "/usr/bin/tccutil",
                  arguments: ["reset", "SystemPolicyAllFiles", "com.daftai.nemu"]),
        ])
    }

    @Test("点允许前已恢复访问时不重置，保留刚读到的菜单状态")
    func repairPreservesNewGrant() throws {
        let runner = StubCommandRunner(responses: [.init(exitCode: 0, stdout: "1", stderr: "")])
        let service = MenuBarHoverService(
            commandRunner: runner, accessChecker: StubAccessChecker(status: .accessible),
            osVersionProvider: { macOS27 }
        )
        #expect(try service.resetDeniedAccess() == .enabled)
        #expect(runner.calls.map(\.executablePath) == ["/usr/bin/defaults"])
    }

    @Test("缺少容器时不触发重置")
    func repairSkipsMissingContainer() throws {
        let runner = StubCommandRunner(responses: [])
        let service = MenuBarHoverService(
            commandRunner: runner, accessChecker: StubAccessChecker(status: .missing),
            osVersionProvider: { macOS27 }
        )
        #expect(try service.resetDeniedAccess() == .unsupportedOS(currentVersion: "27.2.1"))
        #expect(runner.calls.isEmpty)
    }

    @Test("重置命令失败后只报告失败，不尝试扩大作用域")
    func repairDoesNotEscalate() {
        let runner = StubCommandRunner(responses: [.init(exitCode: 1, stdout: "", stderr: "denied")])
        let service = MenuBarHoverService(
            commandRunner: runner, accessChecker: StubAccessChecker(status: .permissionDenied),
            osVersionProvider: { macOS27 }
        )
        #expect(throws: MenuBarHoverServiceError.resetFailed) {
            try service.resetDeniedAccess()
        }
        #expect(runner.calls.count == 1)
    }

    @Test("重载 MenuBarAgent 调用 killall MenuBarAgent")
    func restartsMenuBarAgent() throws {
        let runner = StubCommandRunner(responses: [
            CommandResult(exitCode: 0, stdout: "", stderr: ""),
        ])
        let service = MenuBarHoverService(
            commandRunner: runner,
            accessChecker: StubAccessChecker(status: .accessible),
            osVersionProvider: { macOS27 }
        )

        try service.restartMenuBarAgent()
        #expect(runner.calls == [
            .init(executablePath: "/usr/bin/killall", arguments: ["MenuBarAgent"]),
        ])
    }

    @Test("defaults 布尔值解析覆盖常见格式")
    func parsesBooleanVariants() {
        #expect(MenuBarHoverService.parseDefaultsBoolean("1") == true)
        #expect(MenuBarHoverService.parseDefaultsBoolean("true") == true)
        #expect(MenuBarHoverService.parseDefaultsBoolean("YES\n") == true)
        #expect(MenuBarHoverService.parseDefaultsBoolean("0") == false)
        #expect(MenuBarHoverService.parseDefaultsBoolean("false") == false)
        #expect(MenuBarHoverService.parseDefaultsBoolean("no") == false)
        #expect(MenuBarHoverService.parseDefaultsBoolean("invalid") == nil)
    }
}
