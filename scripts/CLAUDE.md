# scripts/

> L2 | 父级: ../CLAUDE.md

## 成员清单
- `package.sh`: 按 Info.plist 的最低系统版本编译。锁定依赖并打包图标与许可。SIGN_IDENTITY=- 选择临时签名。--install 替换应用。
- `NemuDemo.swift`: SwiftUI 离屏绘制蓝天与 Finder 菜单。复用 Blink 与系统指针，输出 BGRA 帧。
- `render-demo.sh`: 独立编译场景。FFmpeg 编码 H.264。默认写入 `Assets/Nemu-Sky.mp4`。传入新路径以保留原片。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
