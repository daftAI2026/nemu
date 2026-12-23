# Nemu - macOS 27 菜单栏悬停自动隐藏开关

Swift 6.0 + SwiftUI + AppKit + Carbon.HIToolbox + ServiceManagement + CUAPermissionKit + Apple Icon Composer (.icon) + SF Symbols

<directory>
Sources/NemuCore/ - 无头领域核心，负责探测受保护容器权限、读写 com.apple.MenuBar 偏好与快捷键模型校验 (3 文件)
Sources/Nemu/ - SwiftUI 菜单栏应用、左键即切（SF Symbols Magic Replace 动画）右键设参控制器、CUA 权限引导适配、中英双语、Hoopoe 同源 OKLCH token 与原生快捷键框 (9 源码 + Info.plist)
Tests/NemuCoreTests/ - 基于 Swift Testing 的纯单元测试，覆盖偏好服务与快捷键冲突/编码契约，零宿主机副作用 (2 文件)
Assets/ - Apple Icon Composer 液态玻璃图标包 AppIcon.icon 与渲染预览 (AppIcon.icon/)
docs/ - GitHub Pages 双语产品说明页（zh/、en/、Hoopoe OKLCH 静态样式）
scripts/ - 原生 .app 打包、actool 图标编译与代码签名脚本 (1 脚本)
</directory>

<config>
Package.swift - SwiftPM 6.0 构建清单，定义 NemuCore 库、Nemu 可执行文件与 NemuCoreTests 测试目标
Sources/Nemu/Resources/Info.plist - 应用元数据、LSUIElement=true 纯菜单栏声明与 macOS 27.0 最低版本
.gitignore - 忽略 SwiftPM 构建产物、dist/ 打包目录与 Xcode 用户状态
LICENSE - MIT 开源协议
</config>
