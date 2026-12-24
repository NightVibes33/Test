// swift-tools-version: 5.10
import PackageDescription
let package = Package(
    name: "ZenCore",
    platforms: [.iOS("18.0"), .macOS("14.0")],
    products: [.library(name: "ZenCore", targets: ["ZenCore"])],
    targets: [.target(name: "ZenCore"), .testTarget(name: "ZenCoreTests", dependencies: ["ZenCore"])]
)
