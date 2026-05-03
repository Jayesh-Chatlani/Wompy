// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Wompy",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
    ],
    products: [
        // The portable engine: character bible, wrongness engine, knowledge
        // graph, ritual engine, LLM-service abstraction. Drop into any iOS app
        // shell, macOS app, or backend.
        .library(name: "WompyCore", targets: ["WompyCore"]),
        // Talks to Wompy in the terminal. Default uses MockLLM (deterministic,
        // no network). Set ANTHROPIC_API_KEY to swap in real Claude.
        .executable(name: "wompy", targets: ["WompyCLI"]),
    ],
    targets: [
        .target(
            name: "WompyCore",
            path: "Sources/WompyCore"
        ),
        .executableTarget(
            name: "WompyCLI",
            dependencies: ["WompyCore"],
            path: "Sources/WompyCLI"
        ),
        .testTarget(
            name: "WompyCoreTests",
            dependencies: ["WompyCore"],
            path: "Tests/WompyCoreTests"
        ),
    ]
)
