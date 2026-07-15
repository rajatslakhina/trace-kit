// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "TraceKit",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9)
    ],
    products: [
        .library(name: "TraceKit", targets: ["TraceKit"]),
        .executable(name: "TraceKitDemo", targets: ["TraceKitDemo"])
    ],
    targets: [
        .target(
            name: "TraceKit"
        ),
        .executableTarget(
            name: "TraceKitDemo",
            dependencies: ["TraceKit"]
        ),
        .testTarget(
            name: "TraceKitTests",
            dependencies: ["TraceKit"]
        )
    ]
)
