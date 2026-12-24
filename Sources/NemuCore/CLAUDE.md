# Sources/NemuCore/

> L2 | 父级: ../../CLAUDE.md

## 成员清单
- `CommandRunner.swift`: 子进程执行抽象边界，以 `CommandRunning` 协议与 `ProcessCommandRunner` 直接调用绝对路径系统工具，阻断 shell 注入并支持无副作用单测。
- `MenuBarHoverService.swift`: 容器探测区分拒绝与缺键。defaults 读写菜单偏好。重载仅针对 MenuBarAgent。区分目录错误与权限拒绝。重置前复查拒绝状态，tccutil 只撤销 Nemu 的完全磁盘访问记录，随后回读。
- `HotKeyShortcut.swift`: 纯值类型全局快捷键模型，定义 `⌃⌥⌘M` 低冲突默认值、键码与修饰键符号格式化、JSON 持久化及系统保留快捷键冲突校验。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
