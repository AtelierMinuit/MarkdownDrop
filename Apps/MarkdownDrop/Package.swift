// swift-tools-version:5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "MarkdownDrop",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "MarkdownDrop", targets: ["MarkdownDrop"])
    ],
    dependencies: [
        // Package dependencies go here
    ],
    targets: [
        .executableTarget(
            name: "MarkdownDrop",
            dependencies: [],
            resources: [],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "MarkdownDropTests",
            dependencies: ["MarkdownDrop"],
            resources: [
                .copy("TestFixtures")
            ]
        )
    ]
)
