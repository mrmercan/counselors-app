// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CounselorsApp",
    platforms: [
        .macOS(.v15)
    ],
    dependencies: [
        .package(url: "https://github.com/JakubMazur/lucide-icons-swift.git", from: "0.1.0")
    ],
    targets: [
        .executableTarget(
            name: "CounselorsApp",
            dependencies: [
                .product(name: "LucideIcons", package: "lucide-icons-swift")
            ],
            path: "CounselorsApp",
            resources: [
                .process("Assets.xcassets"),
                .copy("Resources")
            ]
        )
    ]
)
