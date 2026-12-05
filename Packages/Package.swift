// swift-tools-version: 6.4

import PackageDescription

// is posible in future add .enableUpcomingFeature("ApproachableConcurrency") feature
let presentationSettings: [SwiftSetting] = []
let strictSettings: [SwiftSetting] = []

let package = Package(
    name: "Packages",
    defaultLocalization: "en",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "Data", targets: ["Data"]),
        .library(name: "Presentation", targets: ["Presentation"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
    ],
    targets: [
        .target(name: "Domain", swiftSettings: strictSettings),
        .target(name: "Data", dependencies: ["Domain"], swiftSettings: strictSettings),
        .target(name: "DesignSystem", swiftSettings: strictSettings),
        .target(
            name: "Presentation",
            dependencies: ["Domain", "DesignSystem"],
            resources: [.process("Resources")],
            swiftSettings: presentationSettings
        ),
        .testTarget(name: "DomainTests", dependencies: ["Domain"], swiftSettings: strictSettings),
        .testTarget(name: "DataTests", dependencies: ["Data"], resources: [.copy("Fixtures")], swiftSettings: strictSettings),
        .testTarget(name: "DesignSystemTests", dependencies: ["DesignSystem"], swiftSettings: strictSettings),
        .testTarget(name: "PresentationTests", dependencies: ["Presentation"], swiftSettings: presentationSettings),
    ],
    swiftLanguageModes: [.v6]
)
