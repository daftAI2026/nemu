<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="" width="96">
  <h1>Nemu</h1>
  <p><strong>平时收起 Mac 的应用菜单，指针移到屏幕顶部时再显示。</strong></p>
  <p><a href="README.md">English</a> · 简体中文</p>
  <p><a href="https://github.com/daftAI2026/nemu/releases/latest">下载</a> · <a href="https://daftai2026.github.io/nemu/zh/">使用指南</a> · <a href="LICENSE">MIT 许可</a></p>
  <img src="docs/assets/nemu.gif" alt="点击眼睛收起左侧菜单，指针移到顶部时显示，再点一次恢复常显" width="960">
</div>

Nemu 只收起「文件」「编辑」「显示」等应用菜单。苹果菜单、应用名称、时钟和状态图标始终可见。再点一次眼睛，就能恢复常显。

## 安装

**需要 Apple 芯片和 macOS 27 或更高版本。** 安装包使用临时签名，**未经 Apple 公证**。Nemu 需要**完全磁盘访问权限**才能修改受保护的菜单栏偏好。请确认信任此版本后再安装。

```sh
brew install --cask daftai2026/tap/nemu
```

如果 Homebrew 要求确认信任，请先检查 [Cask](https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb)，再运行 `brew trust --cask daftai2026/tap/nemu` 并重试。

也可以从[同一发布页](https://github.com/daftAI2026/nemu/releases/latest)下载 [Nemu-macOS-arm64.zip](https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.zip) 和 `SHA256SUMS.txt`。在下载目录执行 `shasum -a 256 -c SHA256SUMS.txt`。校验通过后，解压并把 **Nemu.app** 拖入「应用程序」。

### 首次打开

1. 打开 Nemu。如果 macOS 提示无法验证开发者，请按 [Apple 的说明](https://support.apple.com/zh-cn/102445)，前往「系统设置 → 隐私与安全性」，找到 Nemu，点「仍要打开」。
2. 按引导卡片进入「隐私与安全性 → 完全磁盘访问权限」。添加 Nemu 并打开开关。如果系统提示重新打开，请按提示操作。眼睛图标在菜单栏，不在程序坞。

<details>
<summary>已校验下载包？也可以用终端打开</summary>

仅在来源可信且校验值一致时使用。下面的命令只移除 Nemu 的下载隔离标记，不会让应用获得公证。若系统提示应用已损坏或含恶意软件，请停止安装。

```sh
xattr -d com.apple.quarantine /Applications/Nemu.app
open /Applications/Nemu.app
```
</details>

## 使用

| 操作 | 结果 |
| --- | --- |
| 点击眼睛或按 `⌃⌥⌘M` | 半合眼表示悬停显示，睁眼表示菜单常显。 |
| 指针移到屏幕顶部，再移开 | 悬停模式下，菜单先出现，再收起。 |
| 右键点击眼睛，或按住 ⌥ 点击 | 更改快捷键、设置登录时启动，或重载菜单栏。 |

快捷键无需辅助功能或输入监控权限。开启「减弱动态效果」可跳过 250 毫秒的眨眼动画。Nemu 不轮询菜单栏偏好，正常切换时也不重启菜单栏。

**卸载前先切回睁眼状态。** 退出 Nemu 后，系统会保留最后一次设置。退出并撤销完全磁盘访问权限，再执行 `brew uninstall --cask nemu`，或把手动安装的应用移到废纸篓。

<details>
<summary>工作原理与恢复默认设置</summary>

Nemu 修改的是 macOS 未公开的偏好，系统更新后行为可能改变。以下等效命令需要访问受保护的容器：

```sh
# 悬停显示
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# 恢复常显
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```
</details>

## 从源码构建

需要包含 macOS 27 SDK 的 Xcode 和 Swift 6。请先退出旧版。安装步骤会替换 `/Applications/Nemu.app`。

```sh
git clone https://github.com/daftAI2026/nemu.git
cd nemu
swift test
./scripts/package.sh --install
open /Applications/Nemu.app
```

脚本优先使用本机的 Developer ID Application 或 Apple Development 证书。替换应用后，如果眼睛变暗，请重新检查完全磁盘访问权限。

Nemu 使用 AppKit、SwiftUI 和 SF Symbols。授权引导来自 [CUAPermissionKit](https://github.com/daftAI2026/cua-permission-kit)。
