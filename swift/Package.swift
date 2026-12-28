// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RiceMathLinalgSmall",
    products: [
        .library(name: "RiceMathLinalgSmall", targets: ["RiceMathLinalgSmall"]),
        .executable(name: "RiceMathLinalgSmallExample", targets: ["RiceMathLinalgSmallExample"]),
    ],
    targets: [
        .systemLibrary(name: "CRiceMathLinalgSmall", path: "Sources/CRiceMathLinalgSmall"),
        .target(name: "RiceMathLinalgSmall", dependencies: ["CRiceMathLinalgSmall"]),
        .executableTarget(name: "RiceMathLinalgSmallExample", dependencies: ["RiceMathLinalgSmall"]),
        .testTarget(
            name: "RiceMathLinalgSmallTests",
            dependencies: ["RiceMathLinalgSmall"],
            path: "tests/RiceMathLinalgSmallTests"
        ),
    ],
    swiftLanguageModes: [.v6]
)
