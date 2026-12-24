# Nemu - macOS 27 菜单栏悬停自动隐藏开关

Swift 6.0 + SwiftUI + AppKit + Carbon.HIToolbox + ServiceManagement + CUAPermissionKit + Apple Icon Composer (.icon) + SF Symbols

<directory>
.github/ - 双语 Release 模板与 Pages 部署流程。
Sources/NemuCore/ - 无头领域核心，负责探测容器权限、按授权卡事件重置单项记录、读写 com.apple.MenuBar 偏好与快捷键模型校验 (3 文件)
Sources/Nemu/ - 菜单栏应用（10 个 Swift 文件 + Info.plist）。AppKit 接收点击。SwiftUI 展示 SF Symbols 眨眼过渡与双语设置。CUA 卡片在首次允许时衔接旧授权修复与回读。
Tests/NemuCoreTests/ - Swift Testing 验证授权修复、偏好服务与快捷键契约（2 文件）。测试不写宿主机偏好。
Tests/NemuTests/ - 菜单栏与授权卡测试（2 文件）。验证眨眼、点击透传与授权事件。
Assets/ - Apple Icon Composer 图标包、图标预览与安装底图。MP4 仅留本地。
docs/ - 双语说明页、菜单演示与 DMG 安装截图。
scripts/ - 打包并签名原生应用。从 ZIP 构建拖拽安装 DMG。保留主应用签名。独立使用 SwiftUI 与 FFmpeg 生成演示片。
</directory>

<config>
README.md、README_CN.md - 双语入口。按相同层级说明安装、安全、配置与功能。
Package.swift - SwiftPM 6.0 清单。声明 NemuCore、Nemu 与各自的测试目标。
Sources/Nemu/Resources/Info.plist - 应用元数据、LSUIElement=true 纯菜单栏声明与 macOS 27.0 最低版本
.gitignore - 排除本地录像、SwiftPM 构建产物、dist/ 打包目录与 Xcode 用户状态
LICENSE - MIT 开源协议
</config>
