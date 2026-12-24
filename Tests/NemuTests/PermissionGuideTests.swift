/**
 * [INPUT]: 注入内存容器、命令替身与系统设置替身，驱动真实 CUA 事件入口。
 * [OUTPUT]: 验证允许、重试与跳过的顺序，区分重置和真实授权。
 * [POS]: NemuTests 的授权卡回归测试。不打开设置，不更改系统权限。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation
import NemuCore
import Synchronization
import Testing
@testable import Nemu

// MARK: - 按执行顺序记录副作用

private final class GuideProbe: ContainerAccessChecking, CommandRunning {
    let access = Mutex(ContainerAccessStatus.permissionDenied)
    let events = Mutex<[String]>([])
    let resetCode: Int32

    init(resetCode: Int32 = 0) { self.resetCode = resetCode }

    func checkMenuBarContainerAccess() -> ContainerAccessStatus {
        access.withLock { $0 }
    }

    func run(executablePath: String, arguments: [String]) throws -> CommandResult {
        if executablePath == "/usr/bin/defaults" {
            return CommandResult(exitCode: 0, stdout: "1", stderr: "")
        }
        events.withLock { $0.append(([executablePath] + arguments).joined(separator: " ")) }
        return CommandResult(exitCode: resetCode, stdout: "", stderr: "")
    }

    @MainActor
    func guide() -> PermissionGuideCoordinator {
        let service = MenuBarHoverService(commandRunner: self, accessChecker: self,
            osVersionProvider: { OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0) })
        return PermissionGuideCoordinator(service: service, openSettings: {
            self.events.withLock { $0.append("settings") }
            return true
        }, onAuthorized: { state in
            self.events.withLock { $0.append(state == .enabled ? "enabled" : "unexpected") }
        })
    }

    var history: [String] { events.withLock { $0 } }
}

@MainActor
@Suite("PermissionGuide")
struct PermissionGuideTests {
    private let reset = "/usr/bin/tccutil reset SystemPolicyAllFiles com.daftai.nemu"

    @Test("首次允许先清旧记录再打开设置。重入合并，重试不再次清理")
    func allowAndRetry() async {
        let probe = GuideProbe()
        let guide = probe.guide()
        defer { guide.close() }
        guide.handle(.allow)
        guide.handle(.allow)
        await guide.preparation?.value
        #expect(probe.history == [reset, "settings"])
        guide.handle(.retry)
        await guide.preparation?.value
        #expect(probe.history == [reset, "settings", "settings"])
        probe.access.withLock { $0 = .accessible }
        for _ in 0..<60 where probe.history.last != "enabled" {
            try? await Task.sleep(for: .milliseconds(50))
        }
        #expect(probe.history == [reset, "settings", "settings", "enabled"])
    }

    @Test("跳过与关闭不重置、不打开系统设置")
    func skip() {
        let probe = GuideProbe()
        let guide = probe.guide()
        guide.handle(.later)
        guide.handle(.close)
        #expect(guide.preparation == nil)
        #expect(probe.history.isEmpty)
    }

    @Test("点击前权限已恢复时只回读")
    func alreadyGranted() async {
        let probe = GuideProbe()
        let guide = probe.guide()
        probe.access.withLock { $0 = .accessible }
        guide.handle(.allow)
        await guide.preparation?.value
        #expect(probe.history == ["enabled"])
    }

    @Test("普通文件错误不重置授权，也不打开设置")
    func unrelatedFailure() async {
        let probe = GuideProbe()
        probe.access.withLock { $0 = .unavailable("I/O error") }
        let guide = probe.guide()
        guide.handle(.allow)
        await guide.preparation?.value
        #expect(probe.history.isEmpty)
    }

    @Test("触发后立刻关闭，未开始的重置和设置跳转都应取消")
    func closedBeforeStart() async {
        let probe = GuideProbe()
        let guide = probe.guide()
        guide.handle(.allow)
        let task = guide.preparation
        guide.handle(.close)
        await task?.value
        #expect(probe.history.isEmpty)
    }

    @Test("系统拒绝重置也继续标准引导，不假报已授权")
    func failedReset() async {
        let probe = GuideProbe(resetCode: 1)
        let guide = probe.guide()
        defer { guide.close() }
        guide.handle(.allow)
        await guide.preparation?.value
        #expect(probe.history == [reset, "settings"])
    }
}
