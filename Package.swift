// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "XYZQRKit",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "XYZQRKit", targets: ["XYZQRKit"])
    ],
    dependencies: [
        .package(url: "https://github.com/EFPrefix/EFQRCode.git", exact: "6.2.2")
    ],
    targets: [
        .target(
            name: "XYZQRKit",
            dependencies: [
                .product(name: "EFQRCode", package: "EFQRCode")
            ],
            path: "XYZQRKit/Source",
            resources: [
                .copy("CodeScan.bundle")
            ]
        ),
        .testTarget(
            name: "XYZQRKitTests",
            dependencies: ["XYZQRKit"],
            path: "Tests/XYZQRKitTests"
        )
    ],
    swiftLanguageModes: [.v6]
)
