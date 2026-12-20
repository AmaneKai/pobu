// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Pobu",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "pobu", targets: ["pobu"])
    ],
    targets: [
        .target(
            name: "PobuCore",
            path: "Sources/Pobu"
        ),
        .executableTarget(
            name: "pobu",
            dependencies: ["PobuCore"],
            path: "Sources/PobuCLI"
        ),
        .testTarget(
            name: "PobuTests",
            dependencies: ["PobuCore"],
            path: "Tests/PobuTests"
        ),
    ]
)
