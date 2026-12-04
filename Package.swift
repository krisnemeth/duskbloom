// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Lull",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Lull", path: "Sources/Lull")
    ]
)
