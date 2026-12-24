#!/bin/bash
# [INPUT]: 已校验的 Nemu ZIP、安装器与背景 Swift 文件、dmgbuild 2.0.0。
# [OUTPUT]: 在 ZIP 旁生成同名只读 DMG。卷内仅显示一个双击安装图标。
# [POS]: 构建并签名外层安装器。内层应用保留 ZIP 的原始签名。
# [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
set -euo pipefail

if [[ $# != 1 || "$1" != *.zip || ! -f "$1" ]]; then
    echo "用法: $0 PATH/TO/Nemu-macOS-arm64.zip" >&2
    exit 2
fi
out="${1%.zip}.dmg"
[[ ! -e "$out" ]] || { echo "文件已存在: $out" >&2; exit 1; }
root="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"
trap 'rm -r "$work"' EXIT

# -- 原包只读。安装器与主应用使用不同的标识。 --
bundle="$work/Nemu.app/Contents"
mkdir -p "$bundle"/{Helpers,MacOS,Resources}
ditto -x -k "$1" "$bundle/Helpers"
app="$bundle/Helpers/Nemu.app"
codesign --verify --deep --strict "$app"
plist="$bundle/Info.plist"
cp "$app/Contents/Info.plist" "$plist"
[[ "$(plutil -extract CFBundleIdentifier raw "$plist")" == com.daftai.nemu ]]
plutil -replace CFBundleIdentifier -string com.daftai.nemu.installer "$plist"
plutil -replace CFBundleExecutable -string NemuInstaller "$plist"
cp "$app/Contents/Resources/"{AppIcon.icns,Assets.car} "$bundle/Resources/"
minimum="$(plutil -extract LSMinimumSystemVersion raw "$plist")"
swiftc -swift-version 6 -target "arm64-apple-macosx$minimum" -O -parse-as-library \
    "$root/NemuInstaller.swift" -o "$bundle/MacOS/NemuInstaller"
codesign --force --options runtime --sign - "$work/Nemu.app"
codesign --verify --deep --strict "$work/Nemu.app"

# -- Finder 负责标签。背景不进入应用包。 --
swift "$root/InstallerBackground.swift" "$work/background.png"
(
    cd "$work"
    cat > layout.json <<'JSON'
{
  "title": "Nemu",
  "format": "UDZO",
  "filesystem": "APFS",
  "background": "background.png",
  "icon": "Nemu.app/Contents/Resources/AppIcon.icns",
  "window": {"position": {"x": 200, "y": 120}, "size": {"width": 600, "height": 360}},
  "icon-size": 100,
  "text-size": 12,
  "contents": [{"x": 300, "y": 140, "type": "file", "path": "Nemu.app"}]
}
JSON
    dmgbuild -s layout.json Nemu Nemu.dmg
    hdiutil verify Nemu.dmg
)
mv -n "$work/Nemu.dmg" "$out"
