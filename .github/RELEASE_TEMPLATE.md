<div align="center">
  <img src="https://raw.githubusercontent.com/daftAI2026/nemu/v{{VERSION}}/Assets/AppIcon-preview.png" alt="" width="88">
  <h1>Nemu</h1>
  <p><em>Show app menus on hover. Keep the clock and status icons visible.</em></p>
</div>

### Changelog

{{EN}}

### 更新日志

{{ZH}}

### Install / 安装

Apple silicon · macOS 27+ · [**DMG**](https://github.com/daftAI2026/nemu/releases/download/v{{VERSION}}/Nemu-macOS-arm64.dmg) · [ZIP](https://github.com/daftAI2026/nemu/releases/download/v{{VERSION}}/Nemu-macOS-arm64.zip) · [Homebrew](https://github.com/daftAI2026/nemu/blob/main/README.md#quick-start)

**Not notarized / 未经 Apple 公证** · [First launch](https://github.com/daftAI2026/nemu/blob/main/README.md#first-launch) · [首次打开与授权](https://github.com/daftAI2026/nemu/blob/main/README_CN.md#first-launch)

If macOS cannot verify the installer or app, see [Open Anyway](https://support.apple.com/en-us/102445). The commands below remove quarantine only from a trusted, checksum-verified app in Applications, not the DMG installer. Stop on damage or malware alerts.

若 macOS 无法验证开发者，请参阅[「仍要打开」](https://support.apple.com/zh-cn/102445)。以下命令仅用于移除已安装 Nemu 的下载隔离标记，不适用于 DMG 安装器。请先确认来源可信且校验值一致；若提示损坏或恶意软件，请停止。

```sh
xattr -d com.apple.quarantine /Applications/Nemu.app
open /Applications/Nemu.app
```
