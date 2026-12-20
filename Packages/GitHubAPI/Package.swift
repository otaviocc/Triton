// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "GitHubAPI",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "GitHubAPI",
            targets: ["GitHubAPI"]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/otaviocc/MicroClient.git",
            from: "0.0.27"
        )
    ],
    targets: [
        .target(
            name: "GitHubAPI",
            dependencies: ["MicroClient"]
        ),
        .testTarget(
            name: "GitHubAPITests",
            dependencies: ["GitHubAPI"]
        )
    ]
)
