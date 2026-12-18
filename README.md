# XYZQRKit

## 当前维护方式 / Maintained distribution

只维护 Swift Package Manager。Xcode → Add Package Dependencies，使用 `https://github.com/brandy2015/XYZQRKit.git`，选择 **Branch: `main`**，链接 `XYZQRKit`。最低 iOS/iPadOS 18，使用 Swift 6 语言模式。现有应用应提交 `Package.resolved`，并移除同一产品及共有依赖的 CocoaPods 链接，避免重复链接。

SwiftPM is the only maintained distribution. Add the URL above using the `main` branch and select `XYZQRKit`. Existing CocoaPods releases and tags remain available but receive no new updates. Any CocoaPods instructions below are historical only. [Historical source](https://github.com/brandy2015/XYZQRKit/tree/8cca0e2dccff25c3a993b10a181c2c00eee582ba) · [SwiftPM details](SPM_SUPPORT.md).

XYZQRKit

简洁识别生成QRcode



## Requirements
* Xcode 16 or higher
* iOS 18.0 or higher
* Swift 6

The supported integration is Swift Package Manager. `XYZQRKit.podspec` still describes the library for CocoaPods (iOS 18, Swift 6, EFQRCode 6.2.x). This repository no longer vendors `Pods/`, `Podfile`, or `Podfile.lock`.

## Demo



## Installation

### CocoaPods（历史资料，不再维护）
``` ruby
pod 'XYZQRKit'
```

Use an iOS 18 app target. The pod depends on `EFQRCode` 6.2.x and does not upgrade to EFQRCode 7.

### Manual

Add the Swift package, or compile `XYZQRKit/Source` with EFQRCode 6.2.2. `XYZQRKit/Demo` is the sample app and is not part of the library.

## Example usage
Import XYZQRKit


### Swift Package Manager (iOS 18+)

Add `https://github.com/brandy2015/XYZQRKit.git` in Xcode using branch `main` and select the XYZQRKit product. The package uses Swift 6 language mode and requires iOS 18 or later. UI and permission callbacks are main-actor isolated. Do not link a CocoaPods copy of this package alongside the SPM copy.

Image recognition uses Vision and falls back to CIDetector. Generation keeps the existing `StringToQR` and `StringToBarCode` calls, and can also take a correction level, quiet zone, dot or diamond modules, and a logo background. `ScanQRToString()`, `StringToQR(...)`, and `StringToBarCode(...)` have async overloads. SwiftUI clients can use `QRScannerView` and `QRImageDecoder`.

Camera, photo-library, and bundle-resource behavior still need a device pass. Run the package tests on a Mac with:

```
xcodebuild test -scheme XYZQRKit -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:XYZQRKitTests
```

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
