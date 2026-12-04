// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Drift",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Drift", path: "Sources/Drift")
    ]
)
