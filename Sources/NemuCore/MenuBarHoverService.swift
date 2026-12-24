/**
 * [INPUT]: 依赖 Foundation 与 CommandRunning。tccutil 只用于用户确认的单项重置。
 * [OUTPUT]: 对外提供 MenuBarHoverPreference、ContainerAccessStatus、ContainerAccessChecking、MenuBarHoverState、MenuBarHoverService。
 * [POS]: NemuCore 的核心领域服务，负责探测受保护容器权限、读写 macOS 27 菜单栏悬停显示偏好并按需重载 MenuBarAgent。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation

// ============================================================================
// MARK: - macOS 27 MenuBar 偏好常量
// ============================================================================

/// Apple macOS 27 MenuBarAgent 的隐藏偏好契约
public enum MenuBarHoverPreference {
    public static let minimumMajorVersion = 27
    public static let containerIdentifier = "com.apple.MenuBar"
    public static let domain = "com.apple.MenuBar"
    public static let key = "MenuBarShowMenuItemsOnHover"

    public static let defaultsExecutable = "/usr/bin/defaults"
    public static let killallExecutable = "/usr/bin/killall"
    public static let menuBarAgentProcessName = "MenuBarAgent"

    /// 供用户对照或复制到终端的官方等效命令
    public static let enableTerminalCommand =
        "defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true"

    public static let restoreTerminalCommand =
        "defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover"

    /// 受 TCC 保护的 Group Container 路径
    public static func groupContainerPath(homeDirectory: String = NSHomeDirectory()) -> String {
        URL(fileURLWithPath: homeDirectory)
            .appendingPathComponent("Library/Group Containers")
            .appendingPathComponent(containerIdentifier)
            .path
    }
}

// ============================================================================
// MARK: - 容器访问探测（区分「无完全磁盘访问权限」与「键尚未设置」）
// ============================================================================

/// 对 ~/Library/Group Containers/com.apple.MenuBar 的访问探针结果
public enum ContainerAccessStatus: Equatable, Sendable {
    case accessible
    case permissionDenied
    case missing
}

public protocol ContainerAccessChecking: Sendable {
    func checkMenuBarContainerAccess() -> ContainerAccessStatus
}

/// 通过尝试列举受保护的 Group Container 目录来准确判断 TCC 完全磁盘访问权限
public struct FileManagerContainerAccessChecker: ContainerAccessChecking {
    private let containerPath: String

    public init(containerPath: String = MenuBarHoverPreference.groupContainerPath()) {
        self.containerPath = containerPath
    }

    public func checkMenuBarContainerAccess() -> ContainerAccessStatus {
        let fm = FileManager.default
        var isDirectory: ObjCBool = false
        guard fm.fileExists(atPath: containerPath, isDirectory: &isDirectory), isDirectory.boolValue else {
            return .missing
        }

        do {
            _ = try fm.contentsOfDirectory(atPath: containerPath)
            return .accessible
        } catch let error as NSError {
            // EPERM (1) / EACCES (13) / Cocoa 文件无读取权限均表示尚未授予完全磁盘访问权限
            if error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoPermissionError {
                return .permissionDenied
            }
            if error.domain == NSPOSIXErrorDomain && (error.code == EPERM || error.code == EACCES) {
                return .permissionDenied
            }
            if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError,
               underlying.domain == NSPOSIXErrorDomain,
               (underlying.code == EPERM || underlying.code == EACCES)
            {
                return .permissionDenied
            }
            return .permissionDenied
        }
    }
}

// ============================================================================
// MARK: - 状态模型与领域服务
// ============================================================================

/// 菜单栏悬停自动隐藏开关的权威状态
public enum MenuBarHoverState: Equatable, Sendable {
    /// 已启用：菜单栏图标默认隐藏，指针悬停顶部时显示
    case enabled
    /// 默认状态：菜单栏图标始终显示（键不存在或为 false）
    case defaultVisible
    /// 缺少完全磁盘访问权限，cfprefsd 拒绝读写 com.apple.MenuBar 受保护容器
    case permissionRequired
    /// 当前 macOS 主版本低于 27
    case unsupportedOS(currentVersion: String)
    /// 其余系统错误
    case error(String)

    public var isHoverModeEnabled: Bool {
        self == .enabled
    }

    public var canToggle: Bool {
        switch self {
        case .enabled, .defaultVisible:
            return true
        case .permissionRequired, .unsupportedOS, .error:
            return false
        }
    }
}

/// 服务执行错误
public enum MenuBarHoverServiceError: Error, LocalizedError, Equatable, Sendable {
    case restartFailed(String)
    case resetFailed

    public var errorDescription: String? {
        switch self {
        case let .restartFailed(detail):
            return detail.isEmpty ? "无法重启 MenuBarAgent" : detail
        case .resetFailed:
            return "无法重置 Nemu 的完全磁盘访问记录"
        }
    }
}

/// 读写 macOS 27 菜单栏悬停显示偏好的无头核心服务
public struct MenuBarHoverService: Sendable {
    private let commandRunner: any CommandRunning
    private let accessChecker: any ContainerAccessChecking
    private let osVersionProvider: @Sendable () -> OperatingSystemVersion

    public init(
        commandRunner: any CommandRunning = ProcessCommandRunner(),
        accessChecker: any ContainerAccessChecking = FileManagerContainerAccessChecker(),
        osVersionProvider: @escaping @Sendable () -> OperatingSystemVersion = {
            ProcessInfo.processInfo.operatingSystemVersion
        }
    ) {
        self.commandRunner = commandRunner
        self.accessChecker = accessChecker
        self.osVersionProvider = osVersionProvider
    }

    // ------------------------------------------------------------------------
    // MARK: 读取当前状态
    // ------------------------------------------------------------------------

    public func readState() -> MenuBarHoverState {
        let version = osVersionProvider()
        if version.majorVersion < MenuBarHoverPreference.minimumMajorVersion {
            return .unsupportedOS(currentVersion: Self.formatVersion(version))
        }

        // 先探测容器读取权限：缺乏 FDA 时 defaults read 会伪装成 "Domain not found"
        switch accessChecker.checkMenuBarContainerAccess() {
        case .permissionDenied:
            return .permissionRequired
        case .missing:
            return .unsupportedOS(currentVersion: Self.formatVersion(version))
        case .accessible:
            break
        }

        do {
            let result = try commandRunner.run(
                executablePath: MenuBarHoverPreference.defaultsExecutable,
                arguments: [
                    "-container", MenuBarHoverPreference.containerIdentifier,
                    "read", MenuBarHoverPreference.domain,
                    MenuBarHoverPreference.key,
                ]
            )

            if result.succeeded {
                if let boolValue = Self.parseDefaultsBoolean(result.stdout) {
                    return boolValue ? .enabled : .defaultVisible
                }
                return .error("无法解析偏好值：\(result.stdout)")
            }

            if Self.isMissingKeyOrDomain(stderr: result.stderr) {
                return .defaultVisible
            }

            return .error(Self.nonEmptyMessage(result.stderr, fallback: "读取菜单栏偏好失败（退出码 \(result.exitCode)）"))
        } catch {
            return .error(error.localizedDescription)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 用户确认后，单独撤销 Nemu 的旧授权
    // ------------------------------------------------------------------------

    public func resetDeniedAccess() throws -> MenuBarHoverState {
        let current = readState()
        guard current == .permissionRequired else { return current }
        let result = try commandRunner.run(
            executablePath: "/usr/bin/tccutil",
            arguments: ["reset", "SystemPolicyAllFiles", "com.daftai.nemu"]
        )
        guard result.succeeded else { throw MenuBarHoverServiceError.resetFailed }
        // 重置不等于已授权。只采信容器和菜单偏好的实际读取结果。
        return readState()
    }

    // ------------------------------------------------------------------------
    // MARK: 切换启用 / 恢复默认
    // ------------------------------------------------------------------------

    /// 设置悬停显示开关：开启写入 `-bool true`，关闭则按 Apple 推荐删除该键以恢复默认
    public func setEnabled(_ enabled: Bool) -> MenuBarHoverState {
        let version = osVersionProvider()
        if version.majorVersion < MenuBarHoverPreference.minimumMajorVersion {
            return .unsupportedOS(currentVersion: Self.formatVersion(version))
        }

        if accessChecker.checkMenuBarContainerAccess() == .permissionDenied {
            return .permissionRequired
        }

        do {
            let arguments: [String]
            if enabled {
                arguments = [
                    "-container", MenuBarHoverPreference.containerIdentifier,
                    "write", MenuBarHoverPreference.domain,
                    MenuBarHoverPreference.key,
                    "-bool", "true",
                ]
            } else {
                arguments = [
                    "-container", MenuBarHoverPreference.containerIdentifier,
                    "delete", MenuBarHoverPreference.domain,
                    MenuBarHoverPreference.key,
                ]
            }

            let result = try commandRunner.run(
                executablePath: MenuBarHoverPreference.defaultsExecutable,
                arguments: arguments
            )

            if !result.succeeded {
                // 删除不存在的键视为已处于默认状态
                if !enabled && Self.isMissingKeyOrDomain(stderr: result.stderr) {
                    return .defaultVisible
                }
                if Self.isWritePermissionError(stderr: result.stderr) {
                    return .permissionRequired
                }
                return .error(Self.nonEmptyMessage(result.stderr, fallback: "写入菜单栏偏好失败（退出码 \(result.exitCode)）"))
            }

            // 写后回读自证：确保磁盘偏好真实落盘
            return readState()
        } catch {
            return .error(error.localizedDescription)
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 重载 MenuBarAgent
    // ------------------------------------------------------------------------

    /// 向 MenuBarAgent 发送终止信号；launchd (KeepAlive=true) 会立即拉起新实例应用偏好
    public func restartMenuBarAgent() throws {
        let result = try commandRunner.run(
            executablePath: MenuBarHoverPreference.killallExecutable,
            arguments: [MenuBarHoverPreference.menuBarAgentProcessName]
        )
        if !result.succeeded {
            throw MenuBarHoverServiceError.restartFailed(
                Self.nonEmptyMessage(result.stderr, fallback: "killall MenuBarAgent 返回退出码 \(result.exitCode)")
            )
        }
    }

    // ------------------------------------------------------------------------
    // MARK: 解析辅助
    // ------------------------------------------------------------------------

    public static func parseDefaultsBoolean(_ raw: String) -> Bool? {
        switch raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "1", "true", "yes":
            return true
        case "0", "false", "no":
            return false
        default:
            return nil
        }
    }

    private static func isMissingKeyOrDomain(stderr: String) -> Bool {
        let lowered = stderr.lowercased()
        return lowered.contains("does not exist")
            || lowered.contains("not found")
            || lowered.contains("could not find key")
    }

    private static func isWritePermissionError(stderr: String) -> Bool {
        let lowered = stderr.lowercased()
        return lowered.contains("could not write domain")
            || lowered.contains("operation not permitted")
            || lowered.contains("sandbox")
    }

    private static func formatVersion(_ version: OperatingSystemVersion) -> String {
        if version.patchVersion > 0 {
            return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        }
        return "\(version.majorVersion).\(version.minorVersion)"
    }

    private static func nonEmptyMessage(_ text: String, fallback: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : trimmed
    }
}
