// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Pics",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(
            name: "Pics",
            targets: ["Pics"]
        )
    ],
    dependencies: [
        .package(
            name: "SessionService",
            path: "../SessionService"
        ),
        .package(
            name: "AuthSession",
            path: "../AuthSession"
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
            name: "Pics",
            dependencies: [
                .product(name: "SessionServiceInterface", package: "SessionService"),
                .product(name: "AuthSessionServiceInterface", package: "AuthSession"),
                .product(name: "ClipboardService", package: "Utilities"),
                "DesignSystem",
                "FoundationExtensions",
                "MicroContainer",
                "PicsAltTextService",
                "PicsRepository",
                "PicsPersistenceService",
                "Route"
            ]
        ),
        .target(
            name: "PicsAltTextService"
        ),
        .target(
            name: "PicsNetworkService",
            dependencies: [
                "MicroClient",
                "OMGAPI"
            ]
        ),
        .target(
            name: "PicsPersistenceService",
            dependencies: [
                .product(name: "AuthSessionServiceInterface", package: "AuthSession")
            ]
        ),
        .target(
            name: "PicsRepository",
            dependencies: [
                "PicsNetworkService",
                "PicsPersistenceService",
                .product(name: "SessionServiceInterface", package: "SessionService"),
                .product(name: "AuthSessionServiceInterface", package: "AuthSession")
            ]
        ),
        .testTarget(
            name: "PicsTests",
            dependencies: [
                .product(name: "AuthSessionServiceTestSupport", package: "AuthSession"),
                .product(name: "ClipboardServiceTestSupport", package: "Utilities"),
                .product(name: "SessionServiceTestSupport", package: "SessionService"),
                "MicroClientTestSupport",
                "Pics",
                "PicsAltTextService"
            ]
        )
    ]
)
