# Sources/Nemu/

> L2 | 父级: ../../CLAUDE.md

## 成员清单
- `NemuApp.swift`: `@main` 入口与 `NemuAppDelegate`，以 accessory 模式驻留菜单栏，无 Dock 图标与主窗口。
- `StatusBarController.swift`: 菜单栏状态项控制器，实现左键一键切换开关、右键（或 ⌥+左键）展开原生设置弹窗，按 Observation 自动同步图标。
- `NemuViewModel.swift`: `@MainActor @Observable` 状态协调器，按需探测与切换偏好、绑定全局热键与 `SMAppService.mainApp` 登录启动，零后台轮询。
- `NemuStyle.swift`: 唯一视觉 token 入口，复用 Hoopoe OKLCH 中性色表与 13/12pt 字号、4/6/8/12/16/24pt 间距、0.5pt 线宽及 250ms ease-out 动效。
- `NemuPopoverView.swift`: 纯 SwiftUI 右键设置弹窗，采用原生 Switch 与快捷键输入框，无冗余解释文案与命令复制项。
- `ShortcutRecorderButton.swift`: 封装原生 AppKit `NSTextField`（`roundedBezel` + 原生焦点环）与内置 `xmark.circle.fill` 清除按钮的快捷键录制控件。
- `GlobalHotKeyCenter.swift`: 基于 Carbon `RegisterEventHotKey` 的内核级全局热键管理器，零辅助功能/输入监控权限、空闲 0% CPU 并实时检测键位冲突。
- `PhosphorIcon.swift`: 内嵌 Phosphor Icons（MIT）`moon-fill` 与 `moon-regular` 官方 SVG 路径，提供 SwiftUI `Shape` 与静态缓存的 18×18pt Retina 模板 `NSImage`。
- `Resources/Info.plist`: 应用标识 `com.daftai.nemu`、`LSUIElement = true` 纯菜单栏配置、Icon Composer 图标名 `AppIcon` 及 `LSMinimumSystemVersion = 27.0`。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
