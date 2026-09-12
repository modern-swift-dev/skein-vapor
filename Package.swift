// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SkeinVapor",
    platforms: [
        .macOS(.v15),
        .iOS(.v17),
        .tvOS(.v17),
        .watchOS(.v10),
        .visionOS(.v1)
    ],
    products: [
        .library(name: "SkeinVapor", targets: ["SkeinVapor"])
    ],
    dependencies: [
        .package(url: "https://github.com/modern-swift-dev/skein-swift", from: "1.0.4"),
        .package(url: "https://github.com/vapor/vapor.git", exact: "4.122.0"),
        .package(url: "https://github.com/swiftlang/swift-docc-plugin", exact: "1.5.0")
    ],
    targets: [
        .target(
            name: "SkeinVapor",
            dependencies: [
                .product(name: "Skein", package: "skein-swift"),
                .product(name: "Vapor", package: "vapor", condition: .when(platforms: [.macOS, .linux]))
            ]
        ),
        .testTarget(
            name: "SkeinVaporTests",
            dependencies: [
                "SkeinVapor",
                .product(name: "Skein", package: "skein-swift"),
                .product(name: "Vapor", package: "vapor", condition: .when(platforms: [.macOS, .linux]))
            ]
        )
    ],
    swiftLanguageModes: [.v6]
)
