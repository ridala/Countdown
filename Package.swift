// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Countdown",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "Countdown", targets: ["Countdown"]),
        .library(name: "CountdownCore", targets: ["CountdownCore"]),
    ],
    targets: [
        .target(
            name: "CountdownCore"
        ),
        .executableTarget(
            name: "Countdown",
            dependencies: ["CountdownCore"]
        ),
        .testTarget(
            name: "CountdownCoreTests",
            dependencies: ["CountdownCore"]
        ),
    ]
)
