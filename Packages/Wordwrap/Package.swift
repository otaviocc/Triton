// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Wordwrap",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "Wordwrap",
            targets: ["WordwrapNetworkService"]
        )
    ],
    dependencies: [
        .package(
            name: "OMGAPI",
            path: "../OMGAPI"
        ),
        .package(
            url: "https://github.com/otaviocc/MicroClient.git",
            from: "0.0.27"
        )
    ],
    targets: [
        .target(
            name: "WordwrapNetworkService",
            dependencies: ["OMGAPI", "MicroClient"]
        )
    ]
)
