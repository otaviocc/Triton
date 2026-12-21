// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "UpdateCheck",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "UpdateCheck",
            targets: ["UpdateCheck"]
        )
    ],
    dependencies: [
        .package(
            name: "GitHubAPI",
            path: "../GitHubAPI"
        ),
        .package(
            name: "MicroClientTestSupport",
            path: "../MicroClientTestSupport"
        ),
        .package(
            url: "https://github.com/otaviocc/MicroClient.git",
            from: "0.0.27"
        ),
        .package(
            url: "https://github.com/otaviocc/MicroContainer.git",
            from: "0.0.6"
        )
    ],
    targets: [
        .target(
            name: "UpdateCheck",
            dependencies: [
                "MicroClient",
                "MicroContainer",
                "UpdateCheckRepository"
            ]
        ),
        .target(
            name: "UpdateCheckNetworkService",
            dependencies: [
                "GitHubAPI",
                "MicroClient"
            ]
        ),
        .target(
            name: "UpdateCheckRepository",
            dependencies: [
                "UpdateCheckNetworkService"
            ]
        ),
        .testTarget(
            name: "UpdateCheckTests",
            dependencies: [
                "MicroClientTestSupport",
                "UpdateCheck"
            ]
        )
    ]
)
