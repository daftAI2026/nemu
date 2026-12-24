// swift-tools-version: 6.0
/**
 * [INPUT]: 依赖 SwiftPM、macOS 15+/27+ 原生框架与 daftAI2026/cua-permission-kit 权限引导库（NemuCore 保持零第三方依赖）。
 * [OUTPUT]: 导出 Nemu 可执行文件与无头核心库 NemuCore。分开测试视图与核心。
 * [POS]: 项目唯一构建清单；图标资源由 Assets/AppIcon.icon 经 scripts/package.sh 编译打入 Nemu.app。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import PackageDescription

let package = Package(
    name: "Nemu",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Nemu", targets: ["Nemu"]),
        .library(name: "NemuCore", targets: ["NemuCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/daftAI2026/cua-permission-kit.git", branch: "main"),
    ],
    targets: [
        .target(
            name: "NemuCore",
            exclude: ["CLAUDE.md"]
        ),
        .executableTarget(
            name: "Nemu",
            dependencies: [
                "NemuCore",
                .product(name: "CUAPermissionKit", package: "cua-permission-kit"),
            ],
            exclude: ["CLAUDE.md", "Resources/Info.plist"],
            linkerSettings: [
                .linkedFramework("SwiftUI"),
                .linkedFramework("AppKit"),
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "NemuTests",
            dependencies: ["Nemu"],
            exclude: ["CLAUDE.md"]
        ),
        .testTarget(
            name: "NemuCoreTests",
            dependencies: ["NemuCore"],
            exclude: ["CLAUDE.md"]
        ),
    ]
)
