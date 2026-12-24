<p align="right"><b>macOS 27+</b> · Apple silicon · <a href="https://daftai2026.github.io/nemu/en/">Guide</a> · <a href="https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.dmg">Download DMG</a></p>

<div align="center">
  <img src="Assets/AppIcon-preview.png" alt="" width="88">
  <h1>Nemu</h1>
  <p><b>Hide app menus until you hover at the top of your Mac’s screen. Keep the clock and status icons in sight.</b></p>
  <p>English · <a href="README_CN.md">简体中文</a></p>
  <a href="https://github.com/daftAI2026/nemu/stargazers"><img src="https://img.shields.io/github/stars/daftAI2026/nemu?style=flat-square" alt="Stars"></a>
  <a href="https://github.com/daftAI2026/nemu/releases/latest"><img src="https://img.shields.io/github/v/release/daftAI2026/nemu?label=version&amp;style=flat-square" alt="Version"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue?style=flat-square" alt="MIT"></a>
  <a href="https://github.com/daftAI2026/nemu/commits/main"><img src="https://img.shields.io/github/commit-activity/m/daftAI2026/nemu?style=flat-square" alt="Commits"></a>
  <a href="https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb"><img src="https://img.shields.io/badge/Homebrew-Cask-82501d?style=flat-square&amp;logo=homebrew" alt="Homebrew Cask"></a>
</div>

<p align="center">
  <img src="docs/assets/nemu.gif" alt="Click the eye to hide app menus. Hover to reveal them. Click again to keep them visible." width="1000">
</p>

> 💡 Nemu hides **File, Edit, View** and the other app menus, not the entire menu bar. The Apple menu and active app name stay put.

## Features

- **One-click toggle**: Click the eye to switch between hover and always visible.
- **Global shortcut**: Use `⌃⌥⌘M` from any app, or record your own combination.
- **At a glance**: A half-closed eye means hover mode. An open eye means menus stay visible.
- **Menu bar only**: No Dock icon, no polling and no menu bar restart on a normal toggle.
- **Native controls**: Set Launch at Login, follow the permission guide and use Reduce Motion. English and Simplified Chinese are built in.

## Quick Start

Requires an **Apple silicon Mac running macOS 27 or later**. The app is **not notarized by Apple** and needs **Full Disk Access** to change the menu preference. Only install a build you trust. Choose one method below.

**Install via Homebrew**

```sh
brew install --cask daftai2026/tap/nemu
```

If Homebrew asks for trust, review the [cask](https://github.com/daftAI2026/homebrew-tap/blob/main/Casks/nemu.rb), run `brew trust --cask daftai2026/tap/nemu` and retry.

**Or download the DMG**

1. Download [Nemu for Mac](https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.dmg) and [verify it](#safety).
2. Open the DMG and **drag Nemu to Applications**. Wait for the copy to finish. Do not run the app from the disk image.
3. Open Nemu from Applications. You can eject the disk image in Finder.

<p align="center">
  <img src="docs/assets/install.png" alt="Drag Nemu to Applications" width="540">
</p>

**With an AI agent**

> Check that my Mac meets the requirements in https://github.com/daftAI2026/nemu#quick-start. Show me the Homebrew cask before installing Nemu. Leave the first launch and all permission decisions to me.

<a name="first-launch"></a>

**First launch**

1. If macOS cannot verify Nemu and you trust the download, follow [Apple’s instructions](https://support.apple.com/en-us/102445): go to **System Settings → Privacy & Security** and choose **Open Anyway** for Nemu.
2. Click **Allow** on the Nemu access card. Follow the guide to **Privacy & Security → Full Disk Access**. Add Nemu from Applications, turn it on and reopen it if prompted.

**Try it in Finder**

Click the eye until it is half closed. Move the pointer away from the menu bar, then back to the top. Click again to restore the original view.

```text
Always visible     Finder   File   Edit   View   Go   Window   Help
Hover · away       Finder
Hover · at top     Finder   File   Edit   View   Go   Window   Help
```

<details>
<summary><strong>Other install options: ZIP or source</strong></summary>

**ZIP** · [Download the archive](https://github.com/daftAI2026/nemu/releases/latest/download/Nemu-macOS-arm64.zip), verify it, unzip and move Nemu.app to Applications. It contains the same app as the DMG.

**Build from source** · Use Xcode with the macOS 27 SDK and Swift 6. Quit any running copy first. The install step replaces `/Applications/Nemu.app`.

```sh
git clone https://github.com/daftAI2026/nemu.git
cd nemu
swift test
./scripts/package.sh --install
open /Applications/Nemu.app
```

The script prefers a local Developer ID Application or Apple Development certificate. Run it without `--install` to build only.

</details>

## Safety

**Check a manual download** · Put the DMG or ZIP and `SHA256SUMS.txt` from the [same release](https://github.com/daftAI2026/nemu/releases/latest) in one folder. Run this command there. Look for `OK` next to the exact file you downloaded.

```sh
shasum -a 256 --ignore-missing -c SHA256SUMS.txt
```

- **Signing**: The build uses an ad hoc signature. A matching checksum confirms the file matches the release, not that Apple reviewed it. Stop if the checksum differs or macOS reports damage or malware.
- **Permissions**: Nemu uses Full Disk Access to read and change a protected menu bar preference. This permission is broader than that one setting. The shortcut needs neither Accessibility nor Input Monitoring.
- **Compatibility**: The preference is undocumented. A macOS update could change how it works.

<details>
<summary><strong>Terminal alternative for a trusted, verified download</strong></summary>

First copy Nemu to Applications. The command removes the download quarantine flag from that copy alone. It does not notarize the app.

```sh
xattr -d com.apple.quarantine /Applications/Nemu.app
open /Applications/Nemu.app
```

</details>

## Configuration

Right-click the eye or hold Option while clicking. No configuration file is needed.

| Setting | What it controls |
| --- | --- |
| Show Menu Bar on Hover | On: reveal app menus at the top edge. Off: keep them visible. |
| Shortcut | Defaults to `⌃⌥⌘M`. Record another shortcut or click × to clear it. |
| Launch at Login | Start Nemu when you sign in so the eye and shortcut are available. |

Nemu follows your preferred language. To use a different language just for Nemu, add it under **System Settings → General → Language & Region → Applications**.

## Features in Detail

### Reveal on hover

When the eye is half closed, move the pointer to the top edge to use a menu. Move away to hide it again. The active app’s name stays visible, so you always know which app has focus.

### Keep menus visible

Click the eye until it opens. The menus stay in place even when you move the pointer away. This is useful when sharing your screen or walking someone through a menu.

### Blink animation

The eye changes shape over 250 ms without changing width. Turn on **Reduce Motion** in macOS to switch instantly. Both modes work the same with or without the animation.

### Record a global shortcut

1. Click **Shortcut** and wait for **Press Shortcut**.
2. Hold at least one of Control, Option or Command, then press a key. Press Escape to cancel.
3. If you see a conflict, choose another combination. To restore the default, record `⌃⌥⌘M` again.

<details>
<summary><strong>Why won’t a shortcut register?</strong></summary>

A single letter or Shift plus a letter is not enough. Nemu also rejects common system combinations such as `⌘Space`, `⌘Q` and `⇧⌘4`. Another app may already own a combination that otherwise looks valid.

</details>

### Launch at login

The menu preference belongs to macOS. The eye and shortcut belong to Nemu. Quitting Nemu keeps the last menu setting but removes the eye and shortcut until the next launch.

### Check permissions

After an update, macOS can retain a permission record tied to the previous build. If Full Disk Access looks enabled but Nemu still asks, click **Allow** on the access card. If you skipped it, click the menu bar eye to reopen the card.

The first time you click **Allow** in each run, Nemu checks access again. Only if access is still denied does it try to reset its own Full Disk Access record before opening Settings. Retrying does not reset it again. Nemu cannot grant itself access and only reports success after reading the menu preference.

If macOS refuses the reset, quit Nemu. In Full Disk Access, remove the old Nemu entry, add `/Applications/Nemu.app` again and turn it on.

### Reload the menu bar

If the eye changes but the menus don’t, move away from the top edge first. If the menus still look wrong, choose **Reload Menu Bar**. This restarts `MenuBarAgent` and may briefly interrupt the menu bar.

<details>
<summary><strong>Which macOS preference changes?</strong></summary>

The switch writes or removes `MenuBarShowMenuItemsOnHover`. These equivalent commands require access to the protected container. They are not installation steps.

```sh
# Reveal on hover
defaults -container com.apple.MenuBar write com.apple.MenuBar MenuBarShowMenuItemsOnHover -bool true

# Always show menus
defaults -container com.apple.MenuBar delete com.apple.MenuBar MenuBarShowMenuItemsOnHover
```

</details>

### Update or uninstall

Quit Nemu before updating. Drag Nemu from the DMG or extracted ZIP to Applications and confirm replacement. Homebrew users can run:

```sh
brew update
brew upgrade --cask nemu
```

**Before uninstalling**, switch to the open eye, disable Launch at Login and quit. Revoke Full Disk Access. Move a manually installed app to the Trash, or run:

```sh
brew uninstall --cask nemu
```

## Quick Launchers

<details>
<summary><strong>Spotlight, Terminal and the built-in shortcut</strong></summary>

- **Spotlight**: Press `⌘Space`, type `Nemu` and press Return. Look for the eye in the menu bar, not the Dock.
- **Terminal**: Start the installed app with `open -a Nemu`. This launches Nemu without toggling the menu setting.
- **Already running?** Press `⌃⌥⌘M` or your custom shortcut to switch modes without opening a launcher.

</details>

## Community

[Report a bug or request a feature](https://github.com/daftAI2026/nemu/issues/new). For menu issues, include the macOS and Nemu versions, installation method, active app, eye state and what happens when you move away from the top edge. Crop private details out of screenshots.

Thanks to the [contributors](https://github.com/daftAI2026/nemu/graphs/contributors) and to [CUAPermissionKit](https://github.com/daftAI2026/cua-permission-kit) for the permission guide.

<a href="https://github.com/daftAI2026/nemu/graphs/contributors"><img src="https://github.com/singkia.png?size=96" alt="singkia" width="48"></a>

## Support

- [Star Nemu](https://github.com/daftAI2026/nemu) or share the [installation guide](https://daftai2026.github.io/nemu/en/) with someone who prefers a quieter menu bar.
- Test the [latest release](https://github.com/daftAI2026/nemu/releases/latest) after a macOS update and let us know if the hover behavior changes.
- [Send a pull request](https://github.com/daftAI2026/nemu/pulls) with a focused fix, regression test or improvement to either language guide.

## License

Nemu is available under the [MIT License](LICENSE).
