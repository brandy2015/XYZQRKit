XYZQRKit

简洁识别生成QRcode



## Requirements
* Xcode 12.0.1 or higher
* iOS 13.0 or higher (may work on previous versions, just did not test it)
* ARC
* Swift 5.3

## Demo



## Installation

### CocoaPods

``` ruby
pod 'XYZQRKit'
```

### Manual

Add XYZQRKit folder into your project.

## Example usage
Import XYZQRKit


### Swift Package Manager (iOS 18+)

Add `https://github.com/brandy2015/XYZQRKit.git` in Xcode using branch `spm-ios18` and select the XYZQRKit product. The package uses Swift 6 language mode and requires iOS 18 or later. UI and permission callbacks are main-actor isolated. Do not link the CocoaPods copy or its shared XYZPathKit dependency alongside the SPM copy. Simulator compilation is verified; camera and resource behavior require device testing.

<!-- SPM-SUPPORT-BEGIN -->
## Swift Package Manager / SPM 支持

- iOS / iPadOS 18.0+; Swift 6 language mode; Swift tools 6.0+.
- Verified: Xcode 27.3, Swift 6.4.4, iOS 27.3 SDK, generic iOS Simulator build targeting iOS 18.0, including nine-package joint build on 2026-12-18.
- Branch: `spm-ios18` (not a stable release tag).
- Xcode: File > Add Package Dependencies > `https://github.com/brandy2015/XYZQRKit.git` > Branch `spm-ios18` > product `XYZQRKit`.
- Swift package dependency: `.package(url: "https://github.com/brandy2015/XYZQRKit.git", branch: "spm-ios18")`.
- Target dependency: `.product(name: "XYZQRKit", package: "XYZQRKit")`.
- Import: `import XYZQRKit`.
- Do not link the CocoaPods copy of this package or its shared dependencies alongside SPM. Keep application Package.resolved under version control.
- Actual device, iOS 18 runtime and CocoaPods regression tests are not yet verified. See [SPM support](SPM_SUPPORT.md).
<!-- SPM-SUPPORT-END -->
