// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "LinienCore",
    platforms: [.iOS(.v17)],
    products: [.library(name: "LinienCore", targets: ["LinienCore"])],
    targets: [
        .target(name: "LinienCore"),
        .testTarget(name: "LinienCoreTests", dependencies: ["LinienCore"]),
    ],
    swiftLanguageModes: [.v5]
)
