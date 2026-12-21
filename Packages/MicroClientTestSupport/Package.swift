// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "MicroClientTestSupport",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "MicroClientTestSupport",
            targets: ["MicroClientTestSupport"]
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
            name: "MicroClientTestSupport",
            dependencies: [
                "MicroClient"
            ]
        )
    ]
)
