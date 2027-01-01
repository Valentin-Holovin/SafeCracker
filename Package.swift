// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "SafeCracker",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "SafeCracker", targets: ["SafeCracker"])
    ],
    targets: [
        .executableTarget(
            name: "SafeCracker",
            path: "Sources/SafeCracker",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("SceneKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("GameKit")
            ]
        )
    ]
)
