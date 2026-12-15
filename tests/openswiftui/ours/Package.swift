// swift-tools-version: 6.3
// The probe built against OpenSwiftUI.  OPENSWIFTUI_DIR = checkout of github.com/OpenSwiftUIProject/OpenSwiftUI
// (its directory must be called OpenSwiftUI so that the package identity matches).
import PackageDescription
import Foundation

let openSwiftUIDir = ProcessInfo.processInfo.environment["OPENSWIFTUI_DIR"] ?? "../../../../OpenSwiftUI"

let package = Package(
    name: "Probe",
    platforms: [.macOS(.v15)],
    dependencies: [.package(path: openSwiftUIDir)],
    targets: [
        .executableTarget(
            name: "Probe",
            dependencies: [.product(name: "OpenSwiftUI", package: "OpenSwiftUI")],
            path: "Sources",
            swiftSettings: [.define("USE_OPENSWIFTUI"), .swiftLanguageMode(.v5)]
        ),
    ]
)
