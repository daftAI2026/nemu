#!/bin/bash
# [INPUT]: Swift 6 编译离屏场景与应用眨眼视图。FFmpeg 读取 BGRA 帧。
# [OUTPUT]: 参数指定新 MP4 路径。默认写入 Assets/Nemu-Sky.mp4。拒绝覆盖。
# [POS]: 演示片构建入口。独立于应用打包与签名。
# [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$root/Assets/Nemu-Sky.mp4}"
if [[ -e "$out" ]]; then
    echo "文件已存在，请指定新路径：$out" >&2
    exit 1
fi
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

swiftc -swift-version 6 -parse-as-library -O "$root/scripts/NemuDemo.swift" \
    "$root/Sources/Nemu/EyeGlyphView.swift" "$root/Sources/Nemu/NemuStyle.swift" \
    -o "$work/scene"

"$work/scene" | ffmpeg -hide_banner -loglevel error -nostdin \
    -f rawvideo -pixel_format bgra -video_size 1920x1080 -framerate 60 -i - \
    -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,setparams=range=tv:color_primaries=bt709:color_trc=bt709:colorspace=bt709' \
    -c:v libx264 -preset medium -crf 14 -an -movflags +faststart "$work/demo.mp4"
mv -n "$work/demo.mp4" "$out"
