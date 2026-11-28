// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "ctrmac",
    platforms: [.macOS("26.0")],
    products: [
        .executable(name: "ctrmac", targets: ["ctrmac"])
    ],
    targets: [
        .executableTarget(name: "ctrmac", path: "Sources/ctrmac", resources: [
            .process("Resources/intro.jpg"),
            .process("Resources/logo.png"),
            .copy("Resources/port")
        ])
    ]
)
