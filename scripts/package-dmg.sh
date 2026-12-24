#!/bin/bash
# [INPUT]: 已校验的 Nemu ZIP、AppKit 背景脚本和构建工具 dmgbuild 2.0.0。
# [OUTPUT]: ZIP 旁的同名只读 DMG。保留原应用签名，拒绝覆盖。
# [POS]: 发布阶段只封装现有应用，不重新编译、签名或安装。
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

ditto -x -k "$1" "$work"
app="$work/Nemu.app"
codesign --verify --deep --strict "$app"
[[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" == com.daftai.nemu ]]
swift "$root/InstallerBackground.swift" "$work/background.png"

# Finder 按点定位。背景和 Applications 链接仅存在于镜像中。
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
  "contents": [
    {"x": 150, "y": 140, "type": "file", "path": "Nemu.app"},
    {"x": 450, "y": 140, "type": "link", "path": "/Applications"}
  ]
}
JSON
    dmgbuild -s layout.json Nemu Nemu.dmg
    hdiutil verify Nemu.dmg
)
mv -n "$work/Nemu.dmg" "$out"
