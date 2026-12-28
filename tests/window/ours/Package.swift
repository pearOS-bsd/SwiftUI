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
            // Apple's SwiftUICore interface is loaded next to our modules (AppKit imports it); the mandatory SIL linker then
            // takes bodies of equal mangled names from it and aborts ("DESERIALIZATION FAILURE ... SILFunction type mismatch").
            swiftSettings: [.swiftLanguageMode(.v5), .unsafeFlags(["-Xllvm", "-sil-disable-pass=mandatory-linker"])]
        ),
    ]
)
