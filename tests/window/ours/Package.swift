// swift-tools-version: 6.3
// The window program built against our SwiftUI (upstream/SwiftUI).
import PackageDescription

let package = Package(
    name: "Window",
    platforms: [.macOS(.v15)],
    dependencies: [.package(path: "../../../upstream/SwiftUI")],
    targets: [
        .executableTarget(
            name: "Window",
            dependencies: [.product(name: "SwiftUI", package: "SwiftUI")],
            path: "Sources",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
