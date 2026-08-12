// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PitcherShared",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "PitcherShared",
            targets: ["PitcherShared"]
        ),
        .executable(
            name: "PitcherValidation",
            targets: ["PitcherValidation"]
        )
    ],
    targets: [
        .target(
            name: "PitcherShared",
            path: "Sources/PitcherShared"
        ),
        .executableTarget(
            name: "PitcherValidation",
            dependencies: ["PitcherShared"],
            path: "Validation"
        ),
        .testTarget(
            name: "PitcherSharedTests",
            dependencies: ["PitcherShared"],
            path: "Tests/PitcherSharedTests"
        )
    ]
)
