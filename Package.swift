// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MiddleC",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "MiddleC", targets: ["MiddleC"]),
    ],
    targets: [
        // Pure logic, no AppKit/SwiftUI/CoreMIDI/AVFoundation, so it is fast to test.
        .target(name: "MiddleCCore"),
        // SwiftUI app and system adapters.
        .executableTarget(name: "MiddleC", dependencies: ["MiddleCCore"]),
        .testTarget(name: "MiddleCCoreTests", dependencies: ["MiddleCCore"]),
    ],
    swiftLanguageModes: [.v6]
)
