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
            // AppKit imports a module named SwiftUICore. Give it ours, as upstream/SwiftUI does for its own targets:
            // with Apple's loaded too, the compiler takes function bodies of equal mangled names from it and
            // aborts (DESERIALIZATION FAILURE ... SILFunction type mismatch).
            swiftSettings: [.swiftLanguageMode(.v5), .unsafeFlags(["-module-alias", "SwiftUICore=SwiftUIKernel"])]
        ),
    ]
)
