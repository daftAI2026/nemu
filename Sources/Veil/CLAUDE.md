# Sources/Veil/

> L2 | 父级: ../../CLAUDE.md

## 成员清单
- `VeilApp.swift`: 纯 SwiftUI `@main` 入口，以 `MenuBarExtra`（`.window` 样式）常驻菜单栏，动态切换缓存的 Phosphor 闭眼/睁眼模板图标。
- `VeilViewModel.swift`: `@MainActor @Observable` 状态协调器，按需探测与切换偏好、管理 `SMAppService.mainApp` 登录启动及系统设置跳转，零后台轮询。
- `VeilPopoverView.swift`: 纯 SwiftUI 弹窗界面，按权限/系统/开关状态分流渲染，提供完全磁盘访问引导、一键开关、MenuBarAgent 重载与终端命令复制。
- `PhosphorIcon.swift`: 内嵌 Phosphor Icons（MIT）`eye-closed-bold` 与 `eye-bold` 官方 SVG 路径及极简解析器，提供 SwiftUI `Shape` 与静态缓存的 18×18pt Retina 模板 `NSImage`。
- `Resources/Info.plist`: 应用标识 `com.daftai.veil`、`LSUIElement = true` 纯菜单栏配置、Icon Composer 图标名 `AppIcon` 及 `LSMinimumSystemVersion = 27.0`。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
