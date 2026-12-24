<div align="center">
  <img src="https://raw.githubusercontent.com/daftAI2026/nemu/v{{VERSION}}/Assets/AppIcon-preview.png" alt="" width="80">
  <h2>Nemu v{{VERSION}}</h2>
  <p>Apple silicon · macOS 27+ · <strong>Not notarized / 未经 Apple 公证</strong></p>
</div>

[**Download / 下载安装包**](https://github.com/daftAI2026/nemu/releases/download/v{{VERSION}}/Nemu-macOS-arm64.zip) · [English guide](https://github.com/daftAI2026/nemu/blob/v{{VERSION}}/README.md) · [中文指南](https://github.com/daftAI2026/nemu/blob/v{{VERSION}}/README_CN.md)

### What’s new

{{EN}}

### 更新内容

{{ZH}}

### Install / 安装

```sh
brew install --cask daftai2026/tap/nemu
```

If prompted, review the [cask](https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb) before trusting it. / 若提示信任，请先检查 Cask，再运行 `brew trust --cask daftai2026/tap/nemu` 并重试。

**Manual / 手动安装** — Download the ZIP and SHA256SUMS.txt into the same folder. Verify, unzip and move Nemu.app to Applications. / 将 ZIP 和校验文件下载到同一目录，在该目录执行校验。通过后解压，将 Nemu.app 拖入「应用程序」。

```sh
shasum -a 256 -c SHA256SUMS.txt
```

SHA-256 · `{{SHA256}}`

### First launch / 首次打开

This build is ad hoc signed. If macOS cannot verify the developer, open Nemu once, then choose **System Settings → Privacy & Security → Open Anyway** for Nemu. Follow the guide to grant **Full Disk Access** for the protected menu bar preference.

本版使用临时签名。若 macOS 无法验证开发者，先尝试打开 Nemu，再到「系统设置 → 隐私与安全性」为 Nemu 选择「仍要打开」。按引导授予**完全磁盘访问权限**，用于修改受保护的菜单栏偏好。

**Terminal alternative / 终端备选** — Only for a trusted, checksum-verified copy. This removes the download quarantine flag from Nemu alone. Do not proceed on a damage or malware alert. / 仅在信任来源且校验一致时使用。命令只移除 Nemu 的下载隔离标记。若系统提示损坏或恶意软件，请停止安装。

```sh
xattr -d com.apple.quarantine /Applications/Nemu.app
open /Applications/Nemu.app
```

[Apple’s first-launch guide / Apple 官方说明](https://support.apple.com/en-us/102445)
