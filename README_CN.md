<p align="right"><a href="./README.md">English</a> | <strong>简体中文</strong></p>

<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="Veil 应用图标" width="112" />
  <h1>Veil</h1>
  <p><em>为 macOS 27 隐藏功能「悬停显示菜单栏图标」打造的纯 SwiftUI 极简菜单栏开关。</em></p>
</div>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square" alt="License"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2027+-black.svg?style=flat-square" alt="macOS 27+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138.svg?style=flat-square" alt="Swift 6.0">
</p>

## 背景与原理

Apple 已在 **macOS 27** 的 `MenuBarAgent`（`MenuBarCore`）中内置了类似 iPadOS 的菜单栏悬停显示开关，对应受保护容器 `com.apple.MenuBar` 中的隐藏偏好键 `MenuBarShowMenuItemsOnHover`：

```bash
# 启用：默认隐藏菜单栏图标，指针悬停顶部时显示
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# 恢复默认：始终显示菜单栏图标
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```

**Veil** 用零第三方依赖的纯 SwiftUI `MenuBarExtra` 把它封装成一个轻量小工具：

- **零后台消耗**：无定时器、无轮询、无 Dock 图标（`LSUIElement = true`），仅在打开弹窗时按需检测状态。
- **精准权限诊断**：通过探测 `~/Library/Group Containers/com.apple.MenuBar` 可读性，准确区分「未授予完全磁盘访问权限」与「默认未设置」，一键跳转系统设置并在访达定位 App。
- **即时生效**：支持切换时自动重启 `MenuBarAgent`（由 `launchd` `KeepAlive = true` 立即拉起），无需注销重登。
- **原生视觉**：应用图标基于 [Phosphor Icons](https://phosphoricons.com/)（`eye-closed` / `eye`，MIT 协议），并使用 Apple **Icon Composer**（`Assets/AppIcon.icon`）构建 macOS 27 液态玻璃多图层图标。

## 为什么需要「完全磁盘访问权限」

在 macOS 27 中，`~/Library/Group Containers/com.apple.MenuBar` 属于受系统保护的受限应用组容器（`com.apple.private.security.restricted-application-groups`）。在未授予**完全磁盘访问权限**时，无论是终端还是第三方应用执行 `defaults -container com.apple.MenuBar`，都会被 `cfprefsd` 拒绝。

在 **系统设置 → 隐私与安全性 → 完全磁盘访问权限** 中勾选 `Veil.app` 后，即可正常读写该系统偏好。

## 构建与安装

需要 **macOS 27+** 及 **Xcode / Swift 6+**。

```bash
# 运行核心单元测试
swift test

# 编译发布版、使用 actool 编译 Icon Composer 图标、签名并安装到 /Applications
./scripts/package.sh --install
open /Applications/Veil.app
```

> `scripts/package.sh` 会优先使用本机 `Developer ID Application` 或 `Apple Development` 证书签名，避免重编后 macOS 重置 TCC 完全磁盘访问授权。

## 致谢

- 图标图形源自 [Phosphor Icons](https://phosphoricons.com/)（MIT 协议）。
- 液态玻璃应用图标由 Apple **Icon Composer** 文档（`Assets/AppIcon.icon`）定义并编译。
