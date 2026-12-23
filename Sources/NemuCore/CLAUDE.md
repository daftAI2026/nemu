# Sources/NemuCore/

> L2 | 父级: ../../CLAUDE.md

## 成员清单
- `CommandRunner.swift`: 子进程执行抽象边界，以 `CommandRunning` 协议与 `ProcessCommandRunner` 直接调用绝对路径系统工具，阻断 shell 注入并支持无副作用单测。
- `MenuBarHoverService.swift`: macOS 27 菜单栏悬停隐藏领域服务，通过 `FileManagerContainerAccessChecker` 区分「无完全磁盘访问权限」与「偏好键未设置」，封装 `defaults -container com.apple.MenuBar` 读写/删除与 `killall MenuBarAgent` 重载。
- `HotKeyShortcut.swift`: 纯值类型全局快捷键模型，定义 `⌃⌥⌘M` 低冲突默认值、键码与修饰键符号格式化、JSON 持久化及系统保留快捷键冲突校验。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
