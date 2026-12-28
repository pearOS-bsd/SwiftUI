// swift-tools-version: 6.3
// The probe built against our SwiftUI (upstream/SwiftUI).  The same sources are built against Apple's with swiftc.
import PackageDescription

let package = Package(
    name: "Probe",
    platforms: [.macOS(.v15)],
    dependencies: [.package(path: "../../../upstream/SwiftUI")],
    targets: [
        .executableTarget(
            name: "Probe",
            dependencies: [.product(name: "SwiftUI", package: "SwiftUI")],
            path: "Sources",
            // Apple's SwiftUICore interface is loaded next to our modules (AppKit imports it); the mandatory SIL linker then
            // takes bodies of equal mangled names from it and aborts ("DESERIALIZATION FAILURE ... SILFunction type mismatch").
            swiftSettings: [.define("USE_OUR_SWIFTUI"), .swiftLanguageMode(.v5), .unsafeFlags(["-Xllvm", "-sil-disable-pass=mandatory-linker"])]
        ),
        // The cases of tests/containers on our SwiftUI (frames only, no comparison).
        .executableTarget(
            name: "Containers",
            dependencies: [.product(name: "SwiftUI", package: "SwiftUI")],
            path: "Containers",
            swiftSettings: [.define("USE_OUR_SWIFTUI"), .swiftLanguageMode(.v5), .unsafeFlags(["-Xllvm", "-sil-disable-pass=mandatory-linker"])]
        ),
    ]
)
