<p align="right"><b>macOS 27+</b> · Apple silicon · <a href="https://daftai2026.github.io/nemu/zh/">使用指南</a> · <a href="https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.dmg">下载 DMG</a></p>

<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="" width="88">
  <h1>Nemu</h1>
  <p><b>平时收起 Mac 的应用菜单，指针移到屏幕顶部时再显示。时钟和状态图标始终可见。</b></p>
  <p><a href="README.md">English</a> · 简体中文</p>
  <a href="https://github.com/daftAI2026/nemu/stargazers"><img src="https://img.shields.io/github/stars/daftAI2026/nemu?style=flat-square" alt="Stars"></a>
  <a href="https://github.com/daftAI2026/nemu/releases/latest"><img src="https://img.shields.io/github/v/release/daftAI2026/nemu?label=version&amp;style=flat-square" alt="Version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue?style=flat-square" alt="MIT"></a>
  <a href="https://github.com/daftAI2026/nemu/commits/main"><img src="https://img.shields.io/github/commit-activity/m/daftAI2026/nemu?style=flat-square" alt="Commits"></a>
  <a href="https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb"><img src="https://img.shields.io/badge/Homebrew-Cask-82501d?style=flat-square&amp;logo=homebrew" alt="Homebrew Cask"></a>
</div>

<p align="center">
  <img src="docs/assets/nemu.gif" alt="点击眼睛收起应用菜单，指针移到顶部时显示，再点一次恢复常显。" width="1000">
</p>

> 💡 Nemu 只收起「文件」「编辑」「显示」等菜单，不隐藏整条菜单栏。苹果菜单和当前应用名称仍留在左侧。

## 功能

- **一键切换**：点击眼睛，在悬停显示和始终显示之间切换。
- **全局快捷键**：在任意应用中按 `⌃⌥⌘M` 即可切换，也可以自己录制组合键。
- **状态一目了然**：半合眼表示悬停显示，睁眼表示菜单常显。
- **只驻留菜单栏**：没有程序坞图标，不轮询偏好，正常切换时不重启菜单栏。
- **原生控件**：支持登录时启动、授权引导和「减弱动态效果」，内置简体中文和英文。

## 快速开始

需要搭载 **Apple 芯片、运行 macOS 27 或更高版本**的 Mac。安装包**未经 Apple 公证**。修改菜单偏好需要**完全磁盘访问权限**。确认信任此版本后，任选一种方式安装。

**通过 Homebrew 安装**

```sh
brew install --cask daftai2026/tap/nemu
```

如果 Homebrew 要求确认信任，先检查 [Cask](https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb)，再运行 `brew trust --cask daftai2026/tap/nemu` 并重试。

**或直接下载 DMG**

1. 下载 [Nemu 安装映像](https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.dmg)，按[安全机制](#安全机制)中的步骤校验。
2. 打开 DMG，**把 Nemu 拖到右侧的「应用程序」**。等复制完成，不要直接运行映像里的应用。
3. 从「应用程序」打开 Nemu。磁盘映像可在访达中自行推出。

<p align="center">
  <img src="docs/assets/install.png" alt="把 Nemu 拖入应用程序" width="540">
</p>

**用 AI 助手安装**

> 请根据 https://github.com/daftAI2026/nemu/blob/main/README_CN.md 检查我的 Mac 是否兼容。安装 Nemu 前先给我看 Homebrew Cask，首次打开和权限确认由我操作。

<a name="first-launch"></a>

**首次打开**

1. 若 macOS 无法验证 Nemu 的开发者，确认来源可信后，按 [Apple 的说明](https://support.apple.com/zh-cn/102445)前往「系统设置 → 隐私与安全性」，为 Nemu 选择「仍要打开」。
2. 在 Nemu 授权卡上点「允许」。跟随引导进入「隐私与安全性 → 完全磁盘访问权限」，添加「应用程序」里的 Nemu 并打开开关。按系统提示重新打开。

**在访达里试一下**

点击眼睛，切到半合眼。把指针移出菜单栏，再移回屏幕顶部。最后再点一次眼睛，恢复常显。

```text
始终显示           访达   文件   编辑   显示   前往   窗口   帮助
悬停显示 · 移开    访达
悬停显示 · 顶部    访达   文件   编辑   显示   前往   窗口   帮助
```

<details>
<summary><strong>其他安装选项：ZIP 或源码</strong></summary>

**ZIP** · [下载压缩包](https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.zip)，校验后解压，将 Nemu.app 拖入「应用程序」。它和 DMG 里的应用完全相同。

**从源码构建** · 需要包含 macOS 27 SDK 的 Xcode 和 Swift 6。先退出旧版。安装步骤会替换 `/Applications/Nemu.app`。

```sh
git clone https://github.com/daftAI2026/nemu.git
cd nemu
swift test
./scripts/package.sh --install
open /Applications/Nemu.app
```

脚本优先使用本机的 Developer ID Application 或 Apple Development 证书。去掉 `--install` 只构建，不安装。

</details>

## 安全机制

**校验手动下载的文件** · 从[同一发布页](https://github.com/daftAI2026/nemu/releases/latest)下载 DMG 或 ZIP 以及 `SHA256SUMS.txt`，放在同一目录。进入该目录执行以下命令，确认所选文件名旁显示 `OK`。

```sh
shasum -a 256 --ignore-missing -c SHA256SUMS.txt
```

- **签名**：安装包使用临时签名。校验通过只表示文件与发布包一致，不代表 Apple 已审核。若校验失败，或系统提示损坏或恶意软件，请停止安装。
- **权限**：Nemu 需要读写受保护的菜单栏偏好。完全磁盘访问权限的范围比这项偏好更广。快捷键不需要辅助功能或输入监控权限。
- **兼容性**：这项偏好没有公开接口，macOS 更新后行为可能改变。

<details>
<summary><strong>终端备选：仅适用于已校验的可信下载包</strong></summary>

以下命令只移除「应用程序」中 Nemu 的下载隔离标记，不会让应用获得公证。先完成拖拽复制或解压安装。

```sh
xattr -d com.apple.quarantine /Applications/Nemu.app
open /Applications/Nemu.app
```

</details>

## 配置

右键点击眼睛，或按住 ⌥ 点击，即可打开设置。不需要编辑配置文件。

| 设置 | 作用 |
| --- | --- |
| 悬停显示菜单栏 | 打开后，指针移到顶部才显示菜单。关闭后，菜单始终可见。 |
| 快捷键 | 默认为 `⌃⌥⌘M`。可以录制新组合，或点 × 清除。 |
| 登录时启动 | 登录后自动启动 Nemu，直接使用眼睛和快捷键。 |

Nemu 跟随系统语言。要单独切换中英文，请在「系统设置 → 通用 → 语言与地区 → 应用程序」中添加 Nemu 并选择语言。

## 功能说明

### 悬停显示

半合眼时，把指针移到顶部就能使用菜单。移开后菜单再次收起。左侧会保留应用名称，方便确认当前在哪个应用里。

### 恢复常显

点击眼睛切回睁眼状态。即使指针离开，菜单也不会消失。共享屏幕或教别人找菜单时，可以先切到这个模式。

### 眨眼动画

眼睛在 250 毫秒内合上再睁开，宽度不变。开启 macOS 的「减弱动态效果」后，图标直接切换，不影响菜单功能。

### 录制全局快捷键

1. 点击「快捷键」输入框，等它显示「请按快捷键」。
2. 按住 Control、Option 或 Command 中的至少一个，再按目标键。按 Esc 取消。
3. 如果提示冲突，换一组按键。要恢复默认值，重新录入 `⌃⌥⌘M`。

<details>
<summary><strong>哪些快捷键不能用？</strong></summary>

不能只用单个字母，也不能只按 Shift 加字母。Nemu 会拦截 `⌘Space`、`⌘Q`、`⇧⌘4` 等系统组合。即使按键符合规则，也可能已被其他应用占用。

</details>

### 登录时启动

菜单是否常显由 macOS 保存，眼睛和快捷键由 Nemu 提供。退出 Nemu 后，菜单保留上次的设置，眼睛和快捷键则要等下次启动才会回来。

### 重新检测权限

更新后如果 macOS 仍记着旧版的签名，系统设置里的开关可能已经打开，Nemu 却依然无法读取菜单偏好。直接点授权卡上的「允许」即可。若已跳过，点击菜单栏里的眼睛重新打开授权卡。

每次运行首次点「允许」时，Nemu 先复查访问。仅在仍被拒绝时尝试重置自己的完全磁盘访问记录，然后打开系统设置。重试不会反复重置。Nemu 不会自行授予权限，只有成功读回偏好才显示完成。

如果系统不允许重置，退出 Nemu，在「完全磁盘访问权限」列表中移除旧的 Nemu 条目，重新添加并启用 `/Applications/Nemu.app`。

### 重载菜单栏

眼睛变了，菜单却没收起？先把指针移出菜单栏。如果仍未生效，点「重载菜单栏」。这会重启 `MenuBarAgent`，菜单栏可能短暂消失。

<details>
<summary><strong>Nemu 修改了哪项系统偏好？</strong></summary>

开关写入或删除 `MenuBarShowMenuItemsOnHover`。以下等效命令需要访问受保护的容器，安装时不必执行。

```sh
# 悬停显示
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# 恢复常显
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```

</details>

### 更新与卸载

更新前先退出 Nemu。手动更新时，将 DMG 中或 ZIP 解压后的 Nemu 拖进「应用程序」，确认替换旧版。使用 Homebrew 的用户执行：

```sh
brew update
brew upgrade --cask nemu
```

**卸载前先切回睁眼状态**，关闭「登录时启动」，退出并撤销完全磁盘访问权限。手动安装的应用可移入废纸篓。使用 Homebrew 的用户执行：

```sh
brew uninstall --cask nemu
```

## 快捷启动器

<details>
<summary><strong>聚焦搜索、终端与内置快捷键</strong></summary>

- **聚焦搜索**：按 `⌘Space`，输入 `Nemu`，按回车。眼睛在菜单栏，不在程序坞。
- **终端**：运行 `open -a Nemu` 启动应用。该命令不会切换菜单模式。
- **已在运行？** 直接按 `⌃⌥⌘M` 或自定义快捷键即可切换，不必再次启动。

</details>

## 社区反馈

欢迎[反馈问题或提出建议](https://github.com/daftAI2026/nemu/issues/new)。遇到菜单异常时，请附上 macOS 和 Nemu 版本、安装方式、当前应用、眼睛状态，以及指针移开后的表现。发截图前请裁掉私人信息。

感谢[项目贡献者](https://github.com/daftAI2026/nemu/graphs/contributors)，以及为授权引导提供支持的 [CUAPermissionKit](https://github.com/daftAI2026/cua-permission-kit)。

<a href="https://github.com/daftAI2026/nemu/graphs/contributors"><img src="https://github.com/singkia.png?size=96" alt="singkia" width="48"></a>

## 支持项目

- 给 [Nemu](https://github.com/daftAI2026/nemu) 点个 Star，或把[安装指南](https://daftai2026.github.io/nemu/zh/)分享给喜欢简洁菜单栏的朋友。
- 更新 macOS 后试试[最新版本](https://github.com/daftAI2026/nemu/releases/latest)。如果悬停行为发生变化，欢迎告诉我们。
- 欢迎[提交 PR](https://github.com/daftAI2026/nemu/pulls)，修复问题、补充回归测试或改进中英文说明。

## 开源协议

Nemu 基于 [MIT 许可](LICENSE) 开源。
