// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "OpenHere",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "OpenHereCore", targets: ["OpenHereCore"]),
        .executable(name: "openhere", targets: ["OpenHereCLI"])
    ],
    targets: [
        .target(
            name: "OpenHereCore",
            path: "Sources/OpenHereCore"
        ),
        .executableTarget(
            name: "OpenHereCLI",
            dependencies: ["OpenHereCore"],
            path: "Sources/OpenHereCLI"
        ),
        .testTarget(
            name: "OpenHereCoreTests",
            dependencies: ["OpenHereCore"],
            path: "Tests/OpenHereCoreTests"
        )
    ]
)
