<p align="right">English | <strong><a href="./README_CN.md">简体中文</a></strong></p>

<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="Nemu App Icon" width="112" />
  <h1>Nemu</h1>
  <p><em>Pure SwiftUI menu bar toggle for macOS 27's hidden "Show Menu Bar Items on Hover" setting.</em></p>
</div>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square" alt="License"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2027+-black.svg?style=flat-square" alt="macOS 27+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138.svg?style=flat-square" alt="Swift 6.0">
</p>

**[Read the documentation site](https://daftai2026.github.io/nemu/en/)**

## What It Does

*Nemu* (ねむ / 眠) lets your macOS 27 menu bar rest quietly out of sight and wake up gently on hover.

Apple brought iPadOS-style hover-to-reveal menu bar items to **macOS 27** (`MenuBarAgent` / `MenuBarCore`), controlled by a hidden preference in the protected `com.apple.MenuBar` container:

```bash
# Enable hover-to-reveal menu bar items
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# Restore default (always visible)
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```

**Nemu** wraps this preference in a minimal, zero-dependency, pure SwiftUI `MenuBarExtra` app:

- **One-click menu bar toggle**: **Left-click** the menu bar icon to toggle hover-hide instantaneously with Apple's native **SF Symbols** `eye` ↔ `eye.half.closed` Magic Replace animation (zero `MenuBarAgent` restart flicker); **right-click** (or `⌥`-click) to open settings.
- **Zero background overhead**: No polling, no timers, no Dock icon (`LSUIElement = true`). Reads state only when you interact or press your hotkey.
- **Customizable global hotkey (zero extra permissions)**: Defaults to a low-collision 3-modifier chord (`⌃⌥⌘M`), customizable via a native macOS shortcut field with built-in clear button. Uses Carbon `RegisterEventHotKey` so it requires **no Accessibility or Input Monitoring permission**, burns **0% idle CPU**, blocks reserved system keys, and detects OS-level shortcut conflicts immediately.
- **Interactive Full Disk Access onboarding**: Powered by [daftAI2026/cua-permission-kit](https://github.com/daftAI2026/cua-permission-kit) — opens System Settings directly to Full Disk Access, docks a draggable **Nemu** card right beneath the Settings window, and detects authorization automatically.
- **Instant live toggle**: Writes `MenuBarShowMenuItemsOnHover` directly without restarting `MenuBarAgent`, with a manual reload button in settings if ever needed.
- **Native macOS 27 craft**: Apple **Icon Composer** (`.icon`) Liquid Glass half-closed eye app icon paired seamlessly with native **SF Symbols** `eye` ↔ `eye.half.closed` in the menu bar.

> Note: Apple's `MenuBarShowMenuItemsOnHover` controls the **left-side application menu items** (File, Edit, View, …) just like iPadOS; right-side Control Center, Clock, and status items remain visible.

## Permissions & Unsigned Builds

1. **Full Disk Access (Required on macOS 27)**:
   `~/Library/Group Containers/com.apple.MenuBar` is a TCC-protected restricted group container (`com.apple.private.security.restricted-application-groups`). Grant **Nemu** access in **System Settings → Privacy & Security → Full Disk Access** so `cfprefsd` permits reading and toggling the preference.
2. **Downloaded unnotarized builds (Gatekeeper)**:
   If you build locally with `./scripts/package.sh --install`, no quarantine flag is set and no extra command is needed. If you download a prebuilt unnotarized `.app` from GitHub Releases and macOS reports it cannot be verified, clear the download quarantine attribute once:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Nemu.app
   ```

## Build & Install

Requires **macOS 27+** and **Xcode / Swift 6+**.

```bash
# Run unit tests
swift test

# Build, compile Icon Composer assets, sign, and install to /Applications
./scripts/package.sh --install
open /Applications/Nemu.app
```

> `scripts/package.sh` automatically signs `Nemu.app` with your local `Developer ID Application` or `Apple Development` certificate when available so macOS preserves your Full Disk Access grant across rebuilds.

## Credits

- Permission onboarding UI powered by [daftAI2026/cua-permission-kit](https://github.com/daftAI2026/cua-permission-kit).
- App icon layered in Apple **Icon Composer** (`Assets/AppIcon.icon`), paired with Apple **SF Symbols**.
