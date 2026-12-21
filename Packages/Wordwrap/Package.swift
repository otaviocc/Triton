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
            targets: ["Wordwrap"]
        )
    ],
    dependencies: [
        .package(
            name: "SessionService",
            path: "../SessionService"
        ),
        .package(
            name: "DesignSystem",
            path: "../DesignSystem"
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
            name: "Route",
            path: "../Route"
        ),
        .package(
            name: "Utilities",
            path: "../Utilities"
        ),
        .package(
            name: "FoundationExtensions",
            path: "../FoundationExtensions"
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
            name: "Wordwrap",
            dependencies: [
                .product(name: "SessionServiceInterface", package: "SessionService"),
                .product(name: "AuthSessionServiceInterface", package: "AuthSession"),
                .product(name: "ClipboardService", package: "Utilities"),
                "DesignSystem",
                "FoundationExtensions",
                "MicroContainer",
                "Route",
                "WordwrapRepository"
            ]
        ),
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
        ),
        .testTarget(
            name: "WordwrapTests",
            dependencies: [
                .product(name: "AuthSessionServiceTestSupport", package: "AuthSession"),
                .product(name: "ClipboardServiceTestSupport", package: "Utilities"),
                .product(name: "SessionServiceTestSupport", package: "SessionService"),
                "MicroClientTestSupport",
                "Wordwrap"
            ]
        )
    ]
)
