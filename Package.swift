// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WashMyMac",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "WashMyMacCore", targets: ["WashMyMacCore"]),
        .executable(name: "WashMyMac", targets: ["WashMyMacApp"])
    ],
    targets: [
        .target(
            name: "WashMyMacCore",
            path: "Sources/WashMyMacCore"
        ),
        .executableTarget(
            name: "WashMyMacApp",
            dependencies: ["WashMyMacCore"],
            path: "Sources/WashMyMacApp"
        ),
        .testTarget(
            name: "WashMyMacCoreTests",
            dependencies: ["WashMyMacCore"],
            path: "Tests/WashMyMacCoreTests"
        )
    ]
)
