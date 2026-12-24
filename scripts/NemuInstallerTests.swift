/**
 * [INPUT]: NemuInstaller.swift 的安装事务与已挂载 DMG 的安装器路径。
 * [OUTPUT]: 断言原包一致、重复安装、同名冲突、软链接和签名损坏时的行为。
 * [POS]: 只在临时目录写入测试副本。不启动 Nemu，不调用生产安装入口。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import Foundation

@main
struct NemuInstallerTests {
    static func main() throws {
        guard CommandLine.arguments.count == 2 else { exit(2) }
        let files = FileManager.default
        let source = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true).resolvingSymlinksInPath()
        let root = files.temporaryDirectory.resolvingSymlinksInPath()
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try files.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: root) }
        let task = NemuInstall(installer: source, directory: root)
        let target = try task.install()
        let inner = source.appendingPathComponent("Contents/Helpers/Nemu.app")
        precondition(files.contentsEqual(atPath: target.path, andPath: inner.path))
        let before = try files.attributesOfItem(atPath: target.path)[.systemFileNumber] as? NSNumber
        let again = try task.install()
        let after = try files.attributesOfItem(atPath: again.path)[.systemFileNumber] as? NSNumber
        precondition(target == again && before != nil && before == after)
        try files.removeItem(at: target)

        // -- 不覆盖同名文件，也不跟随已有软链接。 --
        try Data("keep".utf8).write(to: target)
        do { _ = try task.install(); fatalError("错误覆盖已有文件") }
        catch NemuInstallError.conflict {}
        precondition(files.contents(atPath: target.path) == Data("keep".utf8))
        try files.removeItem(at: target)
        try files.createSymbolicLink(at: target, withDestinationURL: inner)
        do { _ = try task.install(); fatalError("错误跟随软链接") }
        catch NemuInstallError.conflict {}
        try files.removeItem(at: target)

        // -- 只改临时副本。验签失败不得落盘。 --
        let broken = root.appendingPathComponent("Broken.app", isDirectory: true)
        try files.copyItem(at: source, to: broken)
        let icon = broken.appendingPathComponent("Contents/Helpers/Nemu.app/Contents/Resources/AppIcon.icns")
        try Data("invalid".utf8).write(to: icon, options: .atomic)
        do { _ = try NemuInstall(installer: broken, directory: root).install(); fatalError("未拒绝损坏副本") }
        catch NemuInstallError.invalid {}
        let remaining = try files.contentsOfDirectory(atPath: root.path)
        precondition(remaining == ["Broken.app"])
        print("安装、重复打开、同名保护、软链接拒绝、签名损坏检查通过")
    }
}
