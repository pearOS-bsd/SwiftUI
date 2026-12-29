// swift-tools-version: 6.3
// The presentation program built against our SwiftUI (upstream/SwiftUI).  run.sh builds the same file against Apple's.
import PackageDescription

let package = Package(
    name: "Presentation",
    platforms: [.macOS(.v15)],
    dependencies: [.package(path: "../../upstream/SwiftUI")],
    targets: [
        .executableTarget(
            name: "Presentation",
            dependencies: [.product(name: "SwiftUI", package: "SwiftUI")],
            path: ".",
            exclude: ["run.sh"],
            sources: ["main.swift"],
            // see tests/window/ours/Package.swift
            swiftSettings: [.swiftLanguageMode(.v5), .unsafeFlags(["-module-alias", "SwiftUICore=SwiftUIKernel"])]
        ),
    ]
)
