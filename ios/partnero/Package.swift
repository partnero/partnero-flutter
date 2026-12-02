// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "partnero",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "partnero", targets: ["partnero"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "partnero",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            // Partnero/ is the Partnero Swift SDK, copied by scripts/sync-swift-sdk.sh.
            exclude: ["Partnero/VERSION"],
            resources: [
                .process("Partnero/PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
