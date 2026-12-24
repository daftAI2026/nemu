# scripts/

> L2 | 父级: ../CLAUDE.md

## 成员清单
- `NemuInstaller.swift`: 双击后校验内层应用，暂存并独占写入，再按安装路径启动。不同副本不覆盖。
- `NemuInstallerTests.swift`: 用已挂载的安装器测试临时目录。验证首次、重复、同名、软链接与损坏包。
- `InstallerBackground.swift`: AppKit 在浅色底图上绘制双语双击提示。输出 1200×720 的 Retina 背景。
- `package-dmg.sh`: 单独编译并签名安装器，嵌入原签名应用。dmgbuild 2.0.0 生成单图标只读 APFS 镜像。Finder 窗口为 600×360 点。
- `package.sh`: 按 Info.plist 的最低系统版本编译。锁定依赖并打包图标与许可。SIGN_IDENTITY=- 选择临时签名。--install 替换应用。
- `NemuDemo.swift`: SwiftUI 离屏绘制蓝天与 Finder 菜单。复用 Blink 与系统指针，输出 BGRA 帧。
- `render-demo.sh`: 独立编译场景。FFmpeg 编码 H.264。默认写入 `Assets/Nemu-Sky.mp4`。传入新路径以保留原片。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
