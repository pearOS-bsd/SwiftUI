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
            // AppKit imports a module named SwiftUICore. Give it ours, as upstream/SwiftUI does for its own targets:
            // with Apple's loaded too, the compiler takes function bodies of equal mangled names from it and
            // aborts (DESERIALIZATION FAILURE ... SILFunction type mismatch).
            swiftSettings: [.define("USE_OUR_SWIFTUI"), .swiftLanguageMode(.v5), .unsafeFlags(["-module-alias", "SwiftUICore=SwiftUIKernel"])]
        ),
        // The cases of tests/containers on our SwiftUI (frames only, no comparison).
        .executableTarget(
            name: "Containers",
            dependencies: [.product(name: "SwiftUI", package: "SwiftUI")],
            path: "Containers",
            swiftSettings: [.define("USE_OUR_SWIFTUI"), .swiftLanguageMode(.v5), .unsafeFlags(["-module-alias", "SwiftUICore=SwiftUIKernel"])]
        ),
    ]
)
