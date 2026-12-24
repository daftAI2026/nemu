# Sources/Nemu/

> L2 | 父级: ../../CLAUDE.md

## 成员清单
- `L10n.swift`: 自动跟随系统语言的中英双语文案表，含旧授权确认与手动恢复提示，并配合 `Info.plist` 支持 macOS 按应用独立指定语言。
- `NemuApp.swift`: `@main` 入口与 `NemuAppDelegate`，以 accessory 模式驻留菜单栏，首次缺权限时自动拉起 CUA 授权引导。
- `StatusBarController.swift`: 观察开关状态并驱动 EyeGlyphView。左键切换。右键按预测尺寸居中打开弹窗。
- `EyeGlyphView.swift`: NSHostingView 承载系统符号。SwiftUI 只压缩高度。眨眼中点切换 `eye` 与 `eye.half.closed`。减弱动态效果时跳过动画。
- `PermissionGuideCoordinator.swift`: 集成 `daftAI2026/cua-permission-kit` 的完全磁盘访问权限引导协调器，使用系统原生 `com.apple.graphic-icon.internal-drive` 图标、遵循标准 `.repairing -> .awaitingUser -> .granted` 状态机。把成功回读的菜单状态交给视图模型。
- `NemuViewModel.swift`: `@MainActor @Observable` 状态协调器，乐观切换并回读校准偏好（不触发 `MenuBarAgent` 重启闪烁）、绑定全局热键、权限引导与 `SMAppService.mainApp` 登录启动，零后台轮询。修复授权时关闭旧引导，串行重置并回读。
- `NemuStyle.swift`: 定义 Hoopoe OKLCH 中性色、字号、间距与线宽。设置弹窗与眨眼过渡共用 250ms 时长。
- `NemuPopoverView.swift`: 纯 SwiftUI 右键设置弹窗，正常态去除冗余标题与状态复述、首行直达主开关，全原生 Switch 与快捷键输入框。拒绝态需二次确认才触发授权修复。
- `ShortcutRecorderButton.swift`: 封装原生 AppKit `NSTextField`（`roundedBezel` + 光学居中 Cell + 系统字体 + 原生焦点环）与内置 `xmark.circle.fill` 清除按钮。
- `GlobalHotKeyCenter.swift`: 基于 Carbon `RegisterEventHotKey` 的内核级全局热键管理器，零辅助功能/输入监控权限、空闲 0% CPU 并实时检测键位冲突。
- `Resources/Info.plist`: 0.1.0 构建 2。应用标识 `com.daftai.nemu`、中英双语 `CFBundleLocalizations`、`LSUIElement = true` 纯菜单栏配置、Icon Composer 图标名 `AppIcon` 及 `LSMinimumSystemVersion = 27.0`。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
