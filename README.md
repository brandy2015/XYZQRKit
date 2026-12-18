XYZQRKit

简洁识别生成QRcode



## Requirements
* Xcode 16 or higher
* iOS 18.0 or higher
* Swift 6

The supported integration is Swift Package Manager. `XYZQRKit.podspec` still describes the library for CocoaPods (iOS 18, Swift 6, EFQRCode 6.2.x). This repository no longer vendors `Pods/`, `Podfile`, or `Podfile.lock`.

## Demo



## Installation

### CocoaPods

``` ruby
pod 'XYZQRKit'
```

Use an iOS 18 app target. The pod depends on `EFQRCode` 6.2.x and does not upgrade to EFQRCode 7.

### Manual

Add the Swift package, or compile `XYZQRKit/Source` with EFQRCode 6.2.2. `XYZQRKit/Demo` is the sample app and is not part of the library.

## Example usage
Import XYZQRKit


### Swift Package Manager (iOS 18+)

Add `https://github.com/brandy2015/XYZQRKit.git` in Xcode using branch `spm-ios18` and select the XYZQRKit product. The package uses Swift 6 language mode and requires iOS 18 or later. UI and permission callbacks are main-actor isolated. Do not link a CocoaPods copy of this package alongside the SPM copy.

Image recognition uses Vision and falls back to CIDetector. Generation keeps the existing `StringToQR` and `StringToBarCode` calls, and can also take a correction level, quiet zone, dot or diamond modules, and a logo background. `ScanQRToString()`, `StringToQR(...)`, and `StringToBarCode(...)` have async overloads. SwiftUI clients can use `QRScannerView` and `QRImageDecoder`.

Camera, photo-library, and bundle-resource behavior still need a device pass. Run the package tests on a Mac with:

```
xcodebuild test -scheme XYZQRKit -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:XYZQRKitTests
```

<!-- SPM-SUPPORT-BEGIN -->
## Swift Package Manager / SPM 支持

- iOS / iPadOS 18.0+; Swift 6 language mode; Swift tools 6.0+.
- Baseline `spm-ios18` was verified on 2026-12-18 with Xcode 27.3, Swift 6.4.4, and the iOS 27.3 SDK. Rebuild this improvement on a Mac before shipping; this environment has no iOS SDK.
- Branch: `spm-ios18` (not a stable release tag).
- Xcode: File > Add Package Dependencies > `https://github.com/brandy2015/XYZQRKit.git` > Branch `spm-ios18` > product `XYZQRKit`.
- Swift package dependency: `.package(url: "https://github.com/brandy2015/XYZQRKit.git", branch: "spm-ios18")`.
- Target dependency: `.product(name: "XYZQRKit", package: "XYZQRKit")`.
- Import: `import XYZQRKit`.
- Do not link a CocoaPods copy of this package alongside SPM. Keep application Package.resolved under version control.
- EFQRCode stays on 6.2.2. XYZPathKit is no longer a dependency of this package.
- Actual device, iOS 18 runtime and CocoaPods regression tests are not yet verified. See [SPM support](SPM_SUPPORT.md).
<!-- SPM-SUPPORT-END -->
