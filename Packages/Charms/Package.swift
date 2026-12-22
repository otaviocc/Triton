// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Charms",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "Charms",
            targets: ["Charms"]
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
            name: "Charms",
            dependencies: [
                .product(name: "SessionServiceInterface", package: "SessionService"),
                .product(name: "AuthSessionServiceInterface", package: "AuthSession"),
                .product(name: "ClipboardService", package: "Utilities"),
                "CharmsRepository",
                "DesignSystem",
                "FoundationExtensions",
                "MicroContainer",
                "Route"
            ]
        ),
        .target(
            name: "CharmsNetworkService",
            dependencies: ["OMGAPI", "MicroClient"]
        ),
        .target(
            name: "CharmsPersistenceService",
            dependencies: [
                .product(name: "AuthSessionServiceInterface", package: "AuthSession")
            ]
        ),
        .target(
            name: "CharmsRepository",
            dependencies: [
                "CharmsNetworkService",
                "CharmsPersistenceService",
                .product(name: "AuthSessionServiceInterface", package: "AuthSession"),
                .product(name: "SessionServiceInterface", package: "SessionService")
            ]
        ),
        .testTarget(
            name: "CharmsTests",
            dependencies: [
                .product(name: "AuthSessionServiceTestSupport", package: "AuthSession"),
                .product(name: "ClipboardServiceTestSupport", package: "Utilities"),
                .product(name: "SessionServiceTestSupport", package: "SessionService"),
                "MicroClient",
                "MicroClientTestSupport",
                "Charms",
                "CharmsNetworkService",
                "CharmsPersistenceService",
                "CharmsRepository"
            ]
        )
    ]
)
