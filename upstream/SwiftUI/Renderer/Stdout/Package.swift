// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "StdoutRenderer",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "ExampleApp", targets: ["ExampleApp"]),
    ],
    dependencies: [
        .package(path: "../.."),
    ],
    targets: [
        .executableTarget(
            name: "ExampleApp",
            dependencies: [
                .product(name: "SwiftUI", package: "SwiftUI"),
            ],
            path: "ExampleApp"
        ),
        .testTarget(
            name: "StdoutRendererTests",
            dependencies: [
                .product(name: "SwiftUI", package: "SwiftUI"),
                .product(name: "SwiftUITestsSupport", package: "SwiftUI"),
            ]
        ),
    ]
)
