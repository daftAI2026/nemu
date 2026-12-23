<p align="right"><a href="./README.md">English</a> | <strong>简体中文</strong></p>

<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="Nemu 应用图标" width="112" />
  <h1>Nemu</h1>
  <p><em>为 macOS 27 隐藏功能「悬停显示菜单栏图标」打造的纯 SwiftUI 极简菜单栏开关。</em></p>
</div>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square" alt="License"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2027+-black.svg?style=flat-square" alt="macOS 27+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138.svg?style=flat-square" alt="Swift 6.0">
</p>

**[访问在线说明页](https://daftai2026.github.io/nemu/zh/)**

## 背景与原理

**Nemu**（ねむ / 眠）—— 静息时让菜单栏闭眼打盹，指针轻触屏幕顶部时悄然醒来。

Apple 已在 **macOS 27** 的 `MenuBarAgent`（`MenuBarCore`）中内置了类似 iPadOS 的菜单栏悬停显示开关，对应受保护容器 `com.apple.MenuBar` 中的隐藏偏好键 `MenuBarShowMenuItemsOnHover`：

```bash
# 启用：默认隐藏菜单栏图标，指针悬停顶部时显示
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# 恢复默认：始终显示菜单栏图标
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```

**Nemu** 用零第三方依赖的纯 SwiftUI `MenuBarExtra` 把它封装成一个轻量小工具：

- **左键零延迟即切、右键设参**：**左键点击**菜单栏图标立即切换开关，触发原生 **SF Symbols** `eye` ↔ `eye.half.closed`（睁眼 ↔ 微眯打盹）Magic Replace 动画（直接实时生效，不重启菜单栏不闪烁）；**右键点击**（或 `⌥`+左键）展开原生设置弹窗。
- **零后台消耗**：无定时器、无轮询、无 Dock 图标（`LSUIElement = true`），仅在交互或触发热键时按需工作。
- **原生快捷键输入框（零额外权限 + 防冲突）**：默认低冲突三修饰组合 **`⌃⌥⌘M`**，采用原生 AppKit 输入框与内置清除按钮自定义。底层走内核级 Carbon `RegisterEventHotKey`，**无需辅助功能/输入监控权限**、空闲 0% CPU，内置系统保留键拦截并在系统级占用时实时提示。
- **交互式完全磁盘访问引导**：集成 [daftAI2026/cua-permission-kit](https://github.com/daftAI2026/cua-permission-kit)，首次未授权时自动打开系统设置「完全磁盘访问权限」页并在下方贴合浮出可拖拽的 `Nemu` 卡片，拖入授权后自动识别并完成收起。
- **丝滑实时生效**：直接写入 `MenuBarShowMenuItemsOnHover`，由系统 `MenuBarAgent` 实时响应，无需重启整个菜单栏；右键面板保留手动「重载菜单栏」兜底。
- **原生视觉统一**：应用图标采用 Apple **Icon Composer**（`Assets/AppIcon.icon`）构建的 macOS 27 液态玻璃半合眼图标，与菜单栏原生 **SF Symbols** `eye` ↔ `eye.half.closed` 保持完全一致的视觉语言。

> 说明：Apple 的 `MenuBarShowMenuItemsOnHover` 与 iPadOS 保持一致，控制的是**左侧应用菜单项**（文件、编辑、显示等）；右侧时钟、控制中心与状态图标保持常驻。

## 权限与未公证安装说明

1. **完全磁盘访问权限（必需）**：
   在 macOS 27 中，`~/Library/Group Containers/com.apple.MenuBar` 属于受系统保护的受限应用组容器。在 **系统设置 → 隐私与安全性 → 完全磁盘访问权限** 中勾选 `Nemu.app` 后，即可正常读写该系统偏好。
2. **未公证版本与 Gatekeeper 隔离属性**：
   - **本机通过 `./scripts/package.sh --install` 源码构建安装**：文件在本机生成、不带下载隔离标记，**无需**执行额外命令。
   - **从 GitHub Releases 下载未公证（未 Apple 验签）压缩包分发给他人时**：首次打开若系统提示“无法验证开发者 / 已损坏”，只需执行一次清除下载隔离属性命令即可：
     ```bash
     xattr -dr com.apple.quarantine /Applications/Nemu.app
     ```

## 构建与安装

需要 **macOS 27+** 及 **Xcode / Swift 6+**。

```bash
# 运行核心单元测试
swift test

# 编译发布版、使用 actool 编译 Icon Composer 图标、签名并安装到 /Applications
./scripts/package.sh --install
open /Applications/Nemu.app
```

> `scripts/package.sh` 会优先使用本机 `Developer ID Application` 或 `Apple Development` 证书签名，避免重编后 macOS 重置 TCC 完全磁盘访问授权。

## 致谢

- 授权引导组件来自 [daftAI2026/cua-permission-kit](https://github.com/daftAI2026/cua-permission-kit)。
- 液态玻璃应用图标由 Apple **Icon Composer** 文档（`Assets/AppIcon.icon`）定义并编译，菜单栏图标采用 Apple **SF Symbols**。
