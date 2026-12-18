import UIKit

/// Loads images from `CodeScan.bundle` for both Swift Package Manager and the demo target.
enum CodeScanBundle {
    private final class Token {}

    static func image(named name: String) -> UIImage? {
        let stripped = name
            .replacingOccurrences(of: "CodeScan.bundle/", with: "")
            .replacingOccurrences(of: ".png", with: "")
        let unscaled = stripped
            .replacingOccurrences(of: "@2x", with: "")
            .replacingOccurrences(of: "@3x", with: "")
        let fileNames = [stripped, unscaled, "\(unscaled)@2x", "\(unscaled)@3x"]
        for bundle in candidateBundles() {
            if let image = UIImage(named: unscaled, in: bundle, compatibleWith: nil) { return image }
            if let image = UIImage(named: stripped, in: bundle, compatibleWith: nil) { return image }
            if let image = UIImage(named: "CodeScan.bundle/\(unscaled)", in: bundle, compatibleWith: nil) { return image }
            for fileName in fileNames {
                guard let url = bundle.url(forResource: fileName, withExtension: "png")
                        ?? bundle.url(forResource: fileName, withExtension: "png", subdirectory: "CodeScan.bundle"),
                      let image = UIImage(contentsOfFile: url.path) else { continue }
                if let cgImage = image.cgImage, url.lastPathComponent.contains("@3x") {
                    return UIImage(cgImage: cgImage, scale: 3, orientation: .up)
                }
                if let cgImage = image.cgImage, url.lastPathComponent.contains("@2x") {
                    return UIImage(cgImage: cgImage, scale: 2, orientation: .up)
                }
                return image
            }
        }
        return nil
    }

    private static func candidateBundles() -> [Bundle] {
        var bundles: [Bundle] = []
        #if SWIFT_PACKAGE
        bundles.append(Bundle.module)
        if let nested = nestedBundle(named: "CodeScan", in: Bundle.module) {
            bundles.append(nested)
        }
        #endif
        let codeBundle = Bundle(for: Token.self)
        bundles.append(codeBundle)
        if let nested = nestedBundle(named: "CodeScan", in: codeBundle) {
            bundles.append(nested)
        }
        if let resourceURL = codeBundle.resourceURL {
            let copied = resourceURL.appendingPathComponent("CodeScan.bundle")
            if let nested = Bundle(url: copied) {
                bundles.append(nested)
            }
        }
        return bundles
    }

    private static func nestedBundle(named name: String, in bundle: Bundle) -> Bundle? {
        if let url = bundle.url(forResource: name, withExtension: "bundle") {
            return Bundle(url: url)
        }
        let url = bundle.bundleURL.appendingPathComponent("\(name).bundle")
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return Bundle(url: url)
    }
}
