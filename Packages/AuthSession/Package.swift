// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "AuthSession",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "AuthSessionService",
            targets: ["AuthSessionService"]
        ),
        .library(
            name: "AuthSessionServiceInterface",
            targets: ["AuthSessionServiceInterface"]
        ),
        .library(
            name: "AuthSessionServiceTestSupport",
            targets: ["AuthSessionServiceTestSupport"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "AuthSessionServiceInterface",
            dependencies: []
        ),
        .target(
            name: "AuthSessionService",
            dependencies: ["AuthSessionServiceInterface"]
        ),
        .target(
            name: "AuthSessionServiceTestSupport",
            dependencies: ["AuthSessionServiceInterface"]
        ),
        .testTarget(
            name: "AuthSessionServiceTests",
            dependencies: ["AuthSessionService"]
        )
    ]
)
