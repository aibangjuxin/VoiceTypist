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
    dependencies: [],
    targets: [
        .executableTarget(
            name: "App",
            dependencies: [],
            path: "Sources"
        )
    ]
)
