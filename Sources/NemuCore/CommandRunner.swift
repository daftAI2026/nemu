/**
 * [INPUT]: 依赖 Foundation 的 Process、Pipe 与 FileHandle。
 * [OUTPUT]: 对外提供 CommandResult、CommandRunning 协议、ProcessCommandRunner 实现。
 * [POS]: NemuCore 的系统命令执行边界，将外部进程调用抽象为可替换依赖以便纯单元测试。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation

// ============================================================================
// MARK: - 命令执行模型与协议
// ============================================================================

/// 单次子进程执行结果
public struct CommandResult: Equatable, Sendable {
    public let exitCode: Int32
    public let stdout: String
    public let stderr: String

    public init(exitCode: Int32, stdout: String, stderr: String) {
        self.exitCode = exitCode
        self.stdout = stdout
        self.stderr = stderr
    }

    public var succeeded: Bool {
        exitCode == 0
    }
}

/// 抽象的外部命令执行器（DIP：核心业务不直接绑定 Process）
public protocol CommandRunning: Sendable {
    func run(executablePath: String, arguments: [String]) throws -> CommandResult
}

// ============================================================================
// MARK: - 基于 Foundation.Process 的默认实现
// ============================================================================

/// 直接调用绝对路径系统工具，不经过 shell，避免参数转义与注入风险
public struct ProcessCommandRunner: CommandRunning {
    public init() {}

    public func run(executablePath: String, arguments: [String]) throws -> CommandResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()

        // 并发或顺序读尽小输出前先读取管道数据，防止缓冲区阻塞
        let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let stdout = String(decoding: stdoutData, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let stderr = String(decoding: stderrData, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return CommandResult(
            exitCode: process.terminationStatus,
            stdout: stdout,
            stderr: stderr
        )
    }
}
