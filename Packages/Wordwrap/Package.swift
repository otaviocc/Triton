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
            targets: ["WordwrapRepository"]
        )
    ],
    dependencies: [
        .package(
            name: "SessionService",
            path: "../SessionService"
        ),
        .package(
            name: "OMGAPI",
            path: "../OMGAPI"
        ),
        .package(
            name: "AuthSession",
            path: "../AuthSession"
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
        ),
        .target(
            name: "WordwrapPersistenceService",
            dependencies: [
                .product(name: "AuthSessionServiceInterface", package: "AuthSession")
            ]
        ),
        .target(
            name: "WordwrapRepository",
            dependencies: [
                "WordwrapNetworkService",
                "WordwrapPersistenceService",
                .product(name: "AuthSessionServiceInterface", package: "AuthSession"),
                .product(name: "SessionServiceInterface", package: "SessionService")
            ]
        )
    ]
)
