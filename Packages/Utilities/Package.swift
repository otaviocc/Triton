// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Utilities",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "Archiver",
            targets: ["Archiver"]
        ),
        .library(
            name: "ClipboardService",
            targets: ["ClipboardService"]
        ),
        .library(
            name: "ClipboardServiceTestSupport",
            targets: ["ClipboardServiceTestSupport"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "Archiver",
            dependencies: []
        ),
        .target(
            name: "ClipboardService",
            dependencies: []
        ),
        .target(
            name: "ClipboardServiceTestSupport",
            dependencies: ["ClipboardService"]
        ),
        .testTarget(
            name: "ArchiverTests",
            dependencies: ["Archiver"]
        )
    ]
)
