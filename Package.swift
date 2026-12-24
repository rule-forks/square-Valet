// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "square-Valet",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Valet", targets: ["Valet"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/keychain", branch: "main")
    ],
    targets: [
        .target(
            name: "Valet",
            dependencies: [
                .product(name: "Keychain", package: "keychain"),
                .product(name: "Keychain Local Authentication", package: "keychain"),
                .product(name: "Keychain Security", package: "keychain"),
            ]
        ),
        .testTarget(
            name: "ValetTests",
            dependencies: [
                .target(name: "Valet")
            ],
            path: "Tests",
            exclude: ["Adapter", "Header", "Info.plist", "ValetObjectiveCBridgeTests"],
            sources: ["ValetTests", "ValetIntegrationTests"]
        ),
        .testTarget(
            name: "ValetObjectiveCBridgeTests",
            dependencies: [
                .target(name: "Valet")
            ],
            cSettings: [
                .headerSearchPath("../Header")
            ]
        ),
        .testTarget(
            name: "Valet Adapter Tests",
            dependencies: [
                .target(name: "Valet"),
                .product(name: "Keychain", package: "keychain"),
                .product(name: "Keychain Security", package: "keychain"),
            ],
            path: "Tests/Adapter"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro, .test].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
