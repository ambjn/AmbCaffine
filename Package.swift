// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AmbCaffine",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "AmbCaffine"),
        .testTarget(name: "AmbCaffineTests", dependencies: ["AmbCaffine"])
    ]
)
