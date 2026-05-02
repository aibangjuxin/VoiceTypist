// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "VoiceTypist",
    platforms: [.macOS("26.0")],
    products: [
        .executable(
            name: "VoiceTypist",
            targets: ["App"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/soffes/HotKey", from: "0.2.1")
    ],
    targets: [
        .executableTarget(
            name: "App",
            dependencies: [
                .product(name: "HotKey", package: "HotKey")
            ],
            path: "Sources"
        )
    ]
)
