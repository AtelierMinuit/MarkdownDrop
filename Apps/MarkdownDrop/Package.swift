// swift-tools-version:5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.
import PackageDescription

let package = Package(
    name: "MarkdownDrop",
    defaultLocalization: "es",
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
            resources: [
                .copy("Resources")
            ],
            swiftSettings: []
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
