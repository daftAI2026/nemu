<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="" width="96">
  <h1>Nemu</h1>
  <p><strong>Hide your Mac’s app menus until you move the pointer to the top edge.</strong></p>
  <p>English · <a href="README_CN.md">简体中文</a></p>
  <p><a href="https://github.com/daftAI2026/nemu/releases/latest">Download</a> · <a href="https://daftai2026.github.io/nemu/en/">Guide</a> · <a href="LICENSE">MIT</a></p>
  <img src="docs/assets/nemu.gif" alt="Click the eye to hide File, Edit and the other menus. Hover to reveal them. Click again to keep them visible." width="960">
</div>

Nemu hides **File, Edit, View** and the other app menus. The Apple menu, app name, clock and status icons stay visible. Click the eye again to bring the menus back.

## Install

**Apple silicon · macOS 27 or later.** The prebuilt app is ad hoc signed, **not notarized by Apple**. Nemu needs **Full Disk Access** to change the protected menu bar preference. Only proceed if you trust the build.

```sh
brew install --cask daftai2026/tap/nemu
```

If Homebrew asks for trust, review the [cask](https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb), then run `brew trust --cask daftai2026/tap/nemu` and retry.

Or download [Nemu-macOS-arm64.zip](https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.zip) and `SHA256SUMS.txt` from the [same release](https://github.com/daftAI2026/nemu/releases/latest). Check the ZIP in the download folder with `shasum -a 256 -c SHA256SUMS.txt`. If it passes, unzip and move **Nemu.app** to **Applications**.

### First launch

1. Open Nemu. If macOS cannot verify the developer, follow [Apple’s instructions](https://support.apple.com/en-us/102445): **System Settings → Privacy & Security → Open Anyway** for Nemu.
2. Follow the setup card to **Privacy & Security → Full Disk Access**. Add Nemu, enable it and reopen it if prompted. Look for the eye in the menu bar, not the Dock.

<details>
<summary>Terminal alternative for a verified download</summary>

Only if you trust the source and the checksum matches, this removes the download quarantine flag from Nemu. It does not notarize the app. Stop if macOS reports malware or damage.

```sh
xattr -d com.apple.quarantine /Applications/Nemu.app
open /Applications/Nemu.app
```
</details>

## Use

| Action | Result |
| --- | --- |
| Click the eye or press `⌃⌥⌘M` | Half-closed: reveal on hover. Open: always show menus. |
| Move to the top edge, then away | In hover mode, the menus appear and hide again. |
| Right-click or Option-click the eye | Change the shortcut, enable Launch at Login or reload the menu bar. |

The shortcut needs neither Accessibility nor Input Monitoring. Reduce Motion skips the 250 ms blink. Nemu doesn’t poll the preference or restart the menu bar on every toggle.

**Before uninstalling**, switch to the open eye. The setting persists after Nemu quits. Quit, remove Full Disk Access, then run `brew uninstall --cask nemu` or move the app to the Trash.

<details>
<summary>How it works and how to restore the default</summary>

Nemu changes an undocumented macOS preference. Future updates may change it. These equivalent commands require access to the protected container:

```sh
# Reveal on hover
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# Always show menus
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```
</details>

## Build from source

Use Xcode with the macOS 27 SDK and Swift 6. Quit an existing copy first. The install step replaces `/Applications/Nemu.app`.

```sh
git clone https://github.com/daftAI2026/nemu.git
cd nemu
swift test
./scripts/package.sh --install
open /Applications/Nemu.app
```

The script prefers a local Developer ID Application or Apple Development certificate. After replacing the app, check Full Disk Access again if the eye is dimmed.

Built with AppKit, SwiftUI and SF Symbols. Permission setup uses [CUAPermissionKit](https://github.com/daftAI2026/cua-permission-kit).
