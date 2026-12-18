# XYZQRKit — SPM support

<!-- SPM-SUPPORT-BEGIN -->
## Swift Package Manager / SPM 支持

- iOS / iPadOS 18.0+; Swift 6 language mode; Swift tools 6.0+.
- Baseline `main` was verified on 2026-12-18 with Xcode 27.3, Swift 6.4.4, and the iOS 27.3 SDK. Rebuild this improvement on a Mac before shipping; this environment has no iOS SDK.
- Branch: `main` (not a stable release tag).
- Xcode: File > Add Package Dependencies > `https://github.com/brandy2015/XYZQRKit.git` > Branch `main` > product `XYZQRKit`.
- Swift package dependency: `.package(url: "https://github.com/brandy2015/XYZQRKit.git", branch: "main")`.
- Target dependency: `.product(name: "XYZQRKit", package: "XYZQRKit")`.
- Import: `import XYZQRKit`.
- Do not link a CocoaPods copy of this package alongside SPM. Keep application Package.resolved under version control.
- EFQRCode stays on 6.2.2. XYZPathKit is no longer a dependency of this package.
- The iOS 18 runtime and physical devices have not been verified. See [SPM support](SPM_SUPPORT.md).
<!-- SPM-SUPPORT-END -->

## Manifest / 依赖与资源声明

```swift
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
```

## Verification / 验证

Run `swift package dump-package` to inspect the manifest. Build an iOS consumer with `xcodebuild -scheme <consumer-scheme> -destination 'generic/platform=iOS Simulator' IPHONEOS_DEPLOYMENT_TARGET=18.0 build`. UIKit packages are not validated by macOS `swift build`. Package tests cover generate-then-recognize round trips and run with `xcodebuild test -scheme XYZQRKit -destination 'platform=iOS Simulator,name=iPhone 16'`. Test camera preview, photo-library access, and `CodeScan.bundle` images on a device.

## Migration / 迁移

Remove overlapping Pods only after mapping the dependency graph; preserve the original lockfile and use a separate migration branch. Do not raise the application deployment target without approval.

## Distribution policy

Only SwiftPM on `main` is maintained. Prior CocoaPods releases and tags are unchanged; [pre-cutover source](https://github.com/brandy2015/XYZQRKit/tree/8cca0e2dccff25c3a993b10a181c2c00eee582ba). No CocoaPods release is part of this cutover.
