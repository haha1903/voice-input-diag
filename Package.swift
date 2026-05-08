// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "voice-input-diag",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/WhisperKit.git", from: "0.15.0")
    ],
    targets: [
        .executableTarget(
            name: "voice-input-diag",
            dependencies: [.product(name: "WhisperKit", package: "WhisperKit")]
        )
    ]
)
