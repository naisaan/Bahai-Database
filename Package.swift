// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "BahaiDatabase",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "BahaiDatabase", targets: ["BahaiDatabase"]),
    ],
    targets: [
        .target(
            name: "BahaiDatabase",
            resources: [.copy("Resources")]
        ),
        .testTarget(
            name: "BahaiDatabaseTests",
            dependencies: ["BahaiDatabase"],
            resources: [.copy("Golden")]
        ),
    ]
)
