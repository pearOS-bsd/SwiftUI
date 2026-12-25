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
            swiftSettings: [.define("USE_OUR_SWIFTUI"), .swiftLanguageMode(.v5)]
        ),
    ]
)
