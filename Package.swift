// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "scrpy",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "scrpy",
            path: "scrpy"
        )
    ]
)
