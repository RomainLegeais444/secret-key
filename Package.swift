// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Coffre",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Coffre", targets: ["Coffre"]),
        .executable(name: "cle", targets: ["cle"]),
    ],
    targets: [
        .target(name: "CoffreCore"),
        .executableTarget(name: "Coffre", dependencies: ["CoffreCore"]),
        .executableTarget(name: "cle", dependencies: ["CoffreCore"]),
        .testTarget(name: "CoffreCoreTests", dependencies: ["CoffreCore", "Coffre", "cle"]),
    ]
)
