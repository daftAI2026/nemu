// swift-tools-version: 6.0
/**
 * [INPUT]: 依赖 Swift Package Manager 与 macOS 15+/27+ 原生框架（Foundation、SwiftUI、AppKit、ServiceManagement），零第三方依赖。
 * [OUTPUT]: 导出 Veil 可执行文件与可独立测试的无头核心库 VeilCore。
 * [POS]: 项目唯一构建清单；图标资源由 Assets/AppIcon.icon 经 scripts/package.sh 编译打入 Veil.app。
 * [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
 */
import PackageDescription

let package = Package(
    name: "Veil",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Veil", targets: ["Veil"]),
        .library(name: "VeilCore", targets: ["VeilCore"]),
    ],
    targets: [
        .target(
            name: "VeilCore",
            exclude: ["CLAUDE.md"]
        ),
        .executableTarget(
            name: "Veil",
            dependencies: ["VeilCore"],
            exclude: ["CLAUDE.md", "Resources/Info.plist"],
            linkerSettings: [
                .linkedFramework("SwiftUI"),
                .linkedFramework("AppKit"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "VeilCoreTests",
            dependencies: ["VeilCore"],
            exclude: ["CLAUDE.md"]
        ),
    ]
)
