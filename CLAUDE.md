# Veil - macOS 27 菜单栏悬停自动隐藏开关

Swift 6.0 + SwiftUI + AppKit + ServiceManagement + Apple Icon Composer (.icon) + Phosphor Icons (MIT)

<directory>
Sources/VeilCore/ - 无头领域核心，负责探测受保护容器权限与读写 com.apple.MenuBar 偏好 (2 文件)
Sources/Veil/ - 纯 SwiftUI MenuBarExtra 菜单栏应用与 Phosphor 矢量模板图标 (4 源码 + Info.plist)
Tests/VeilCoreTests/ - 基于 Swift Testing 的纯单元测试，零宿主机副作用 (1 文件)
Assets/ - Apple Icon Composer 液态玻璃图标包 AppIcon.icon 与渲染预览 (AppIcon.icon/)
scripts/ - 原生 .app 打包、actool 图标编译与代码签名脚本 (1 脚本)
</directory>

<config>
Package.swift - SwiftPM 6.0 构建清单，定义 VeilCore 库、Veil 可执行文件与 VeilCoreTests 测试目标
Sources/Veil/Resources/Info.plist - 应用元数据、LSUIElement=true 纯菜单栏声明与 macOS 27.0 最低版本
.gitignore - 忽略 SwiftPM 构建产物、dist/ 打包目录与 Xcode 用户状态
LICENSE - MIT 开源协议
</config>
