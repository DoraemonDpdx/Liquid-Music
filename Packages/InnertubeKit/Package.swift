// swift-tools-version: 6.2
import PackageDescription

let settings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "InnertubeKit",
    platforms: [.macOS(.v26)],
    products: [.library(name: "InnertubeKit", targets: ["InnertubeKit"])],
    targets: [
        .target(name: "InnertubeKit", swiftSettings: settings),
        .testTarget(
            name: "InnertubeKitTests",
            dependencies: ["InnertubeKit"],
            resources: [.copy("Fixtures")],
            swiftSettings: settings
        ),
    ]
)
