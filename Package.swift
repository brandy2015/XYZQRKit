// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "XYZQRKit",
    platforms: [.iOS(.v18)],
    products: [.library(name: "XYZQRKit", targets: ["XYZQRKit"])],
    dependencies: [.package(url: "https://github.com/brandy2015/XYZPathKit.git", branch: "spm-ios18"), .package(url: "https://github.com/EFPrefix/EFQRCode.git", exact: "6.2.2")],
    targets: [.target(name: "XYZQRKit", dependencies: [.product(name: "XYZPathKit", package: "XYZPathKit"), .product(name: "EFQRCode", package: "EFQRCode")], path: "XYZQRKit/Source", resources: [.copy("CodeScan.bundle"), .process("ScanResultController.xib")])],
    swiftLanguageModes: [.v6]
)
