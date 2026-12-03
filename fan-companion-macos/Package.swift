// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FanCompanion",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "FanCompanion", targets: ["FanCompanion"]),
        .executable(name: "FanMetricsProbe", targets: ["FanMetricsProbe"]),
    ],
    targets: [
        .target(name: "CSystemMetrics", publicHeadersPath: "include"),
        .target(name: "FanMetrics", dependencies: ["CSystemMetrics"]),
        .executableTarget(name: "FanCompanion", dependencies: ["FanMetrics"]),
        .executableTarget(name: "FanMetricsProbe", dependencies: ["FanMetrics", "CSystemMetrics"]),
        .testTarget(name: "FanMetricsTests", dependencies: ["FanMetrics"]),
    ],
    swiftLanguageModes: [.v6]
)
