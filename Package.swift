// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Duskbloom",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Duskbloom", path: "Sources/Duskbloom")
    ]
)
