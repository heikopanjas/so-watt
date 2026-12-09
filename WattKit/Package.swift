// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "WattKit",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "WattKit", targets: ["WattKit"])
    ],
    targets: [
        .systemLibrary(name: "CIOReport", path: "Sources/CIOReport"),
        .target(name: "WattKit", dependencies: ["CIOReport"]),
        .testTarget(name: "WattKitTests", dependencies: ["WattKit"], resources: [.copy("Fixtures")])
    ],
    swiftLanguageModes: [.v6]
)
