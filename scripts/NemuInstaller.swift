/**
 * [INPUT]: 读取安装器内签名的 Nemu.app。Security 校验应用身份与签名。
 * [OUTPUT]: 首次安装以独占重命名写入应用程序目录。相同副本直接启动。
 * [POS]: 仅在 DMG 中运行。保留系统安全检查，不提权，不替换其他副本。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import AppKit
import Darwin
import Security

// MARK: - 验证源包、暂存副本与目标副本

enum NemuInstallError: Error {
    case invalid, conflict, launch
}

struct NemuInstall {
    let installer: URL
    let directory: URL

    private func proof(_ app: URL) throws -> Data {
        var code: SecStaticCode?
        var info: CFDictionary?
        guard app.resolvingSymlinksInPath() == app,
              SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures), nil) == errSecSuccess,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let fields = info as? [String: Any],
              fields[kSecCodeInfoIdentifier as String] as? String == "com.daftai.nemu",
              let digest = fields[kSecCodeInfoUnique as String] as? Data else {
            throw NemuInstallError.invalid
        }
        return digest
    }

    func install() throws -> URL {
        let files = FileManager.default
        let source = installer.appendingPathComponent("Contents/Helpers/Nemu.app", isDirectory: true)
        let target = directory.appendingPathComponent("Nemu.app", isDirectory: true)
        let expected = try proof(source)
        guard directory.resolvingSymlinksInPath() == directory else { throw NemuInstallError.conflict }
        if files.fileExists(atPath: target.path) {
            guard (try? proof(target)) == expected else { throw NemuInstallError.conflict }
            return target
        }

        // 同卷暂存。即使检查后出现同名文件，RENAME_EXCL 也不会覆盖。
        let stage = directory.appendingPathComponent(".nemu-" + UUID().uuidString, isDirectory: true)
        try files.createDirectory(at: stage, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? files.removeItem(at: stage) }
        let copy = stage.appendingPathComponent("Nemu.app", isDirectory: true)
        try files.copyItem(at: source, to: copy)
        guard try proof(copy) == expected else { throw NemuInstallError.invalid }
        guard renamex_np(copy.path, target.path, UInt32(RENAME_EXCL)) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        guard try proof(target) == expected else { throw NemuInstallError.invalid }
        return target
    }

    @MainActor
    static func launch(_ target: URL) async throws {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        let app = try await NSWorkspace.shared.openApplication(at: target, configuration: config)
        guard app.bundleURL?.resolvingSymlinksInPath() == target.resolvingSymlinksInPath() else {
            throw NemuInstallError.launch
        }
    }
}

// MARK: - Finder 双击入口。安装器不申请主应用的权限。

#if !INSTALLER_TESTS
@main @MainActor
final class NemuInstaller: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = NemuInstaller()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            let task = NemuInstall(installer: Bundle.main.bundleURL.resolvingSymlinksInPath(),
                                   directory: URL(fileURLWithPath: "/Applications", isDirectory: true))
            do {
                let target = try task.install()
                do { try await NemuInstall.launch(target) }
                catch { throw NemuInstallError.launch }
            } catch {
                showFailure(error)
            }
            NSApp.terminate(nil)
        }
    }

    private func showFailure(_ error: Error) {
        let zh = Locale.preferredLanguages.first?.hasPrefix("zh") == true
        let alert = NSAlert()
        alert.messageText = zh ? "Nemu 安装器" : "Nemu Installer"
        switch error {
        case NemuInstallError.conflict:
            alert.informativeText = zh
                ? "「应用程序」中已有不同的 Nemu，安装器未替换它。请先检查已有副本。"
                : "A different copy of Nemu is already in Applications. Review it first. Nothing was replaced."
        case NemuInstallError.invalid:
            alert.informativeText = zh
                ? "无法验证 Nemu。请重新下载并检查校验值。"
                : "Nemu could not be verified. Download it again and check the checksum."
        case NemuInstallError.launch:
            alert.informativeText = zh
                ? "已安装 Nemu。请从「应用程序」打开，并按 macOS 提示操作。"
                : "Nemu is installed. Open it from Applications and follow the macOS prompts."
        default:
            alert.informativeText = (zh ? "无法安装到「应用程序」。" : "Could not install in Applications. ") + error.localizedDescription
        }
        NSApp.activate()
        alert.runModal()
    }
}
#endif
