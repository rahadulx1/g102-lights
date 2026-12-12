// swift-tools-version:6.0
import PackageDescription

// Note: Command Line Tools ship neither a working XCTest nor swift-testing macros,
// so unit tests live in a small executable runner: `swift run G102KitTests`.
let package = Package(
    name: "G102Lights",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "G102Kit"),
        .executableTarget(name: "g102ctl", dependencies: ["G102Kit"]),
        .executableTarget(name: "G102Lights", dependencies: ["G102Kit"]),
        .executableTarget(name: "G102KitTests", dependencies: ["G102Kit"], path: "Tests/G102KitTests"),
    ],
    swiftLanguageModes: [.v5]
)
