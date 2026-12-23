<p align="right">English | <strong><a href="./README_CN.md">简体中文</a></strong></p>

<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="Veil App Icon" width="112" />
  <h1>Veil</h1>
  <p><em>Pure SwiftUI menu bar toggle for macOS 27's hidden "Show Menu Bar Items on Hover" setting.</em></p>
</div>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square" alt="License"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2027+-black.svg?style=flat-square" alt="macOS 27+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138.svg?style=flat-square" alt="Swift 6.0">
</p>

## What It Does

Apple brought iPadOS-style hover-to-reveal menu bar items to **macOS 27** (`MenuBarAgent` / `MenuBarCore`), controlled by a hidden preference in the protected `com.apple.MenuBar` container:

```bash
# Enable hover-to-reveal menu bar items
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# Restore default (always visible)
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```

**Veil** wraps this preference in a minimal, zero-dependency, pure SwiftUI `MenuBarExtra` app:

- **Zero background overhead**: No polling, no timers, no Dock icon (`LSUIElement = true`). Reads state only when you open the popover.
- **Exact TCC diagnostics**: Distinguishes missing **Full Disk Access** from an unset default key by probing `~/Library/Group Containers/com.apple.MenuBar`, with one-click shortcuts to System Settings and Finder.
- **Instant reload**: Optionally restarts `MenuBarAgent` (`launchd` `KeepAlive = true` respawns it immediately) so changes take effect right away.
- **Native macOS 27 craft**: Multi-layer Apple **Icon Composer** (`.icon`) Liquid Glass app icon and Retina menu bar glyphs built from [Phosphor Icons](https://phosphoricons.com/) (`eye-closed` / `eye`, MIT License).

## Why Full Disk Access Is Required

On macOS 27, `com.apple.MenuBar` is a TCC-protected restricted group container (`~/Library/Group Containers/com.apple.MenuBar`). Without **Full Disk Access**, `cfprefsd` rejects reads and writes from both Terminal and third-party apps.

Granting **Veil** access in **System Settings → Privacy & Security → Full Disk Access** lets it read and toggle the official `defaults -container com.apple.MenuBar` preference cleanly—without bypassing any system security boundary.

## Build & Install

Requires **macOS 27+** and **Xcode / Swift 6+**.

```bash
# Run unit tests
swift test

# Build, compile Icon Composer assets, sign, and install to /Applications
./scripts/package.sh --install
open /Applications/Veil.app
```

> `scripts/package.sh` automatically signs `Veil.app` with your local `Developer ID Application` or `Apple Development` certificate when available so macOS preserves your Full Disk Access grant across rebuilds.

## Credits

- Icons from [Phosphor Icons](https://phosphoricons.com/) (`eye-closed-bold`, `eye-bold`, `eye-closed-duotone`), licensed under MIT.
- App icon layered in Apple **Icon Composer** (`Assets/AppIcon.icon`).
