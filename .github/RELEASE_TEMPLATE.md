<div align="center">
  <img src="https://raw.githubusercontent.com/daftAI2026/nemu/v{{VERSION}}/Assets/AppIcon-preview.png" alt="" width="80">
  <h2>Nemu v{{VERSION}}</h2>
  <p>Apple silicon · macOS 27+ · <strong>Not notarized / 未经 Apple 公证</strong></p>
</div>

[**Download DMG · 推荐下载**](https://github.com/daftAI2026/nemu/releases/download/v{{VERSION}}/Nemu-macOS-arm64.dmg) · [ZIP](https://github.com/daftAI2026/nemu/releases/download/v{{VERSION}}/Nemu-macOS-arm64.zip) · [SHA256SUMS.txt](https://github.com/daftAI2026/nemu/releases/download/v{{VERSION}}/SHA256SUMS.txt) · [English guide](https://github.com/daftAI2026/nemu/blob/main/README.md) · [中文指南](https://github.com/daftAI2026/nemu/blob/main/README_CN.md)

### What’s new

{{EN}}

### 更新内容

{{ZH}}

### Install / 安装

**DMG and ZIP contain the same app. Choose one.** Download SHA256SUMS.txt alongside it and run this check in your download folder. Confirm the selected file reports `OK`.

**DMG 与 ZIP 内的应用完全相同，任选一种即可。** 同时下载 SHA256SUMS.txt，在下载目录执行校验，确认所选文件显示 `OK`。

```sh
shasum -a 256 --ignore-missing -c SHA256SUMS.txt
```

**DMG · Recommended / 推荐** — Open the DMG and **double-click Nemu**. The installer copies the app to Applications and opens it. Eject the disk image after launch. / 打开 DMG，**双击中间的 Nemu 图标**，即可安装到「应用程序」并启动。启动后可推出磁盘映像。

An identical copy opens directly. A different copy is never overwritten. Use the ZIP for manual updates. / 若已安装相同副本，安装器直接打开它。不同副本不会被覆盖，请用 ZIP 手动更新。

<p align="center"><img src="https://raw.githubusercontent.com/daftAI2026/nemu/main/docs/assets/install.png" alt="Double-click to install · 双击安装" width="540"></p>

**ZIP** — Unzip and move Nemu.app to Applications. / 解压后将 Nemu.app 拖入「应用程序」。

**Homebrew** — Install the latest version instead of downloading manually. / 也可以直接安装最新版，无需手动下载。

```sh
brew install --cask daftai2026/tap/nemu
```

If Homebrew asks for trust, review the [cask](https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb) first. / 如提示信任，请先检查 Cask，再运行 `brew trust --cask daftai2026/tap/nemu` 并重试。

<details>
<summary>SHA-256 · 校验值</summary>

```text
{{CHECKSUMS}}
```

</details>

### First launch / 首次打开

This build is ad hoc signed. If macOS cannot verify the installer or the app, choose **System Settings → Privacy & Security → Open Anyway** for the blocked item. Only grant **Full Disk Access** to Nemu in Applications, not the installer. This lets Nemu change the protected menu bar preference.

本版使用临时签名。若 macOS 无法验证安装器或应用的开发者，到「系统设置 → 隐私与安全性」为被阻止的项目选择「仍要打开」。只为「应用程序」里的 Nemu 授予**完全磁盘访问权限**，用于修改受保护的菜单栏偏好，不要给安装器授权。

**Terminal alternative / 终端备选** — Only for a trusted, checksum-verified copy. This removes the download quarantine flag from the installed app, not the DMG installer. Do not proceed on a damage or malware alert. / 仅在信任来源且校验一致时使用。命令只适用于已安装的 Nemu，不适用于磁盘映像里的安装器。若系统提示损坏或恶意软件，请停止安装。

```sh
xattr -d com.apple.quarantine /Applications/Nemu.app
open /Applications/Nemu.app
```

[Apple’s first-launch guide / Apple 官方说明](https://support.apple.com/en-us/102445)
