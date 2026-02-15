// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Jarvis",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "Jarvis", targets: ["Jarvis"]),
    ],
    targets: [
        .target(
            name: "Jarvis",
            path: "Jarvis"
        ),
    ]
)
