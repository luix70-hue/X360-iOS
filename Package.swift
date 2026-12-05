// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "X360Core",
    platforms: [
        .iOS(.v15),
        .macOS(.v13)
    ],
    products: [
        .library(name: "X360Core", targets: ["X360Core"])
    ],
    targets: [
        .target(name: "X360Core"),
        .testTarget(name: "X360CoreTests", dependencies: ["X360Core"])
    ]
)
