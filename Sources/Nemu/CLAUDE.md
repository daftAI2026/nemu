# Sources/Nemu/

> L2 | 父级: ../../CLAUDE.md

## 成员清单
- `L10n.swift`: 自动跟随系统语言的中英双语文案表，并配合 `Info.plist` 支持 macOS 按应用独立指定语言。
- `NemuApp.swift`: `@main` 入口与 `NemuAppDelegate`，以 accessory 模式驻留菜单栏，首次缺权限时自动拉起 CUA 授权引导。
- `StatusBarController.swift`: 菜单栏状态项控制器，实现左键零延迟切换（原生 SF Symbols `eye` ↔ `eye.half.closed` Magic Replace 动画）与右键居中对齐设置弹窗（`show` 前预测量 `contentSize`）。
- `PermissionGuideCoordinator.swift`: 集成 `daftAI2026/cua-permission-kit` 的完全磁盘访问权限引导协调器，使用系统原生 `com.apple.graphic-icon.internal-drive` 图标、遵循标准 `.repairing -> .awaitingUser -> .granted` 状态机与双语官方文案。
- `NemuViewModel.swift`: `@MainActor @Observable` 状态协调器，乐观切换并回读校准偏好（不触发 `MenuBarAgent` 重启闪烁）、绑定全局热键、权限引导与 `SMAppService.mainApp` 登录启动，零后台轮询。
- `NemuStyle.swift`: 唯一视觉 token 入口，复用 Hoopoe OKLCH 中性色表与 14/13/12pt 字号、4/6/8/12/16/24pt 间距、0.5pt 线宽及 250ms ease-out 动效。
- `NemuPopoverView.swift`: 纯 SwiftUI 右键设置弹窗，正常态去除冗余标题与状态复述、首行直达主开关，全原生 Switch 与快捷键输入框。
- `ShortcutRecorderButton.swift`: 封装原生 AppKit `NSTextField`（`roundedBezel` + 光学居中 Cell + 系统字体 + 原生焦点环）与内置 `xmark.circle.fill` 清除按钮。
- `GlobalHotKeyCenter.swift`: 基于 Carbon `RegisterEventHotKey` 的内核级全局热键管理器，零辅助功能/输入监控权限、空闲 0% CPU 并实时检测键位冲突。
- `Resources/Info.plist`: 应用标识 `com.daftai.nemu`、中英双语 `CFBundleLocalizations`、`LSUIElement = true` 纯菜单栏配置、Icon Composer 图标名 `AppIcon` 及 `LSMinimumSystemVersion = 27.0`。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
