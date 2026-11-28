// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ARCListeningData",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "ARCListeningData", targets: ["ARCListeningData"]),
        .executable(name: "arc-listening-demo", targets: ["ARCListeningDemo"])
    ],
    targets: [
        .target(
            name: "ARCListeningData",
            resources: [.copy("Resources/synthetic-observations.json")]
        ),
        .executableTarget(name: "ARCListeningDemo", dependencies: ["ARCListeningData"]),
        .testTarget(name: "ARCListeningDataTests", dependencies: ["ARCListeningData"])
    ]
)
