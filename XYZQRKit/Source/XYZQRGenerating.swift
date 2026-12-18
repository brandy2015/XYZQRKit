import UIKit
import CoreImage
import EFQRCode

public enum XYZQRCorrectionLevel: String, Sendable {
    case l = "L"
    case m = "M"
    case q = "Q"
    case h = "H"

    var efLevel: EFInputCorrectionLevel {
        switch self {
        case .l: return .l
        case .m: return .m
        case .q: return .q
        case .h: return .h
        }
    }
}

public enum XYZQRModuleStyle: String, Sendable {
    case square
    case dot
    case diamond

    var pointStyle: any EFPointStyle {
        switch self {
        case .square: return EFSquarePointStyle()
        case .dot: return EFCirclePointStyle()
        case .diamond: return EFDiamondPointStyle()
        }
    }
}

enum XYZGIFTempFile {
    static func write(_ data: Data) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("XYZQRKit-\(UUID().uuidString).gif")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func cleanup(_ url: URL?) {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

enum XYZQRCodeMaking {
    static func qrImage(
        content: String,
        size: CGSize,
        foreground: UIColor,
        background: UIColor,
        logo: UIImage?,
        logoSize: CGSize?,
        correctionLevel: XYZQRCorrectionLevel,
        quietZone: Int,
        moduleStyle: XYZQRModuleStyle,
        logoBackground: UIColor?
    ) -> UIImage? {
        guard size.width > 1, size.height > 1, !content.isEmpty else { return nil }
        let pixelSize = EFIntSize(width: max(1, Int(size.width.rounded())), height: max(1, Int(size.height.rounded())))
        let icon = iconCGImage(logo: logo, logoSize: logoSize, canvas: size, background: logoBackground)
        let resolvedLogoSize: EFIntSize? = {
            guard logo != nil else { return nil }
            let side = logoSize ?? CGSize(width: size.width / 4, height: size.height / 4)
            return EFIntSize(size: side)
        }()
        guard let cgImage = EFQRCode.generate(
            for: content,
            inputCorrectionLevel: correctionLevel.efLevel,
            size: pixelSize,
            backgroundColor: background.xyz_resolvedCGColor,
            foregroundColor: foreground.xyz_resolvedCGColor,
            icon: icon,
            iconSize: resolvedLogoSize,
            pointStyle: moduleStyle.pointStyle
        ) else { return nil }

        let generated = UIImage(cgImage: cgImage)
        let zone = max(0, quietZone)
        guard zone > 0, let modules = moduleCount(for: content, level: correctionLevel), modules > 0 else {
            return draw(generated, to: size, background: background, quality: .none, destination: nil)
        }
        let total = CGFloat(modules + zone * 2)
        let side = min(size.width, size.height)
        let module = side / total
        let codeSide = module * CGFloat(modules)
        let origin = CGPoint(x: (size.width - codeSide) / 2, y: (size.height - codeSide) / 2)
        let destination = CGRect(origin: origin, size: CGSize(width: codeSide, height: codeSide))
        return draw(generated, to: size, background: background, quality: .none, destination: destination)
    }

    static func barcodeImage(
        content: String,
        size: CGSize,
        foreground: UIColor,
        background: UIColor,
        quietSpace: CGFloat
    ) -> UIImage? {
        guard size.width > 1, size.height > 1, !content.isEmpty,
              let data = content.data(using: .utf8),
              let filter = CIFilter(name: "CICode128BarcodeGenerator") else { return nil }
        filter.setDefaults()
        filter.setValue(data, forKey: "inputMessage")
        if filter.inputKeys.contains("inputQuietSpace") {
            filter.setValue(quietSpace, forKey: "inputQuietSpace")
        }
        guard let output = filter.outputImage else { return nil }
        let colored = falseColor(output, foreground: foreground, background: background) ?? output
        return render(colored, to: size, background: background)
    }

    static func ciCode(
        codeType: String,
        content: String,
        size: CGSize,
        foreground: UIColor,
        background: UIColor,
        correctionLevel: String
    ) -> UIImage? {
        guard size.width > 1, size.height > 1, !content.isEmpty,
              let data = content.data(using: .utf8),
              let filter = CIFilter(name: codeType) else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        if filter.inputKeys.contains("inputCorrectionLevel") {
            filter.setValue(correctionLevel, forKey: "inputCorrectionLevel")
        }
        guard let output = filter.outputImage else { return nil }
        let colored = falseColor(output, foreground: foreground, background: background) ?? output
        return render(colored, to: size, background: background)
    }

    static func moduleCount(for content: String, level: XYZQRCorrectionLevel) -> Int? {
        guard let data = content.data(using: .utf8),
              let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue(level.rawValue, forKey: "inputCorrectionLevel")
        guard let extent = filter.outputImage?.extent, extent.width > 0, extent.width.isFinite else { return nil }
        return Int(extent.width.rounded())
    }

    private static func iconCGImage(logo: UIImage?, logoSize: CGSize?, canvas: CGSize, background: UIColor?) -> CGImage? {
        guard let logo else { return nil }
        guard let background else { return logo.cgImage }
        let resolved = logoSize ?? CGSize(width: max(1, canvas.width / 4), height: max(1, canvas.height / 4))
        guard resolved.width > 1, resolved.height > 1 else { return logo.cgImage }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: resolved, format: format)
        let composed = renderer.image { context in
            background.setFill()
            context.fill(CGRect(origin: .zero, size: resolved))
            let pad = min(resolved.width, resolved.height) * 0.12
            logo.draw(in: CGRect(x: pad, y: pad, width: resolved.width - pad * 2, height: resolved.height - pad * 2))
        }
        return composed.cgImage ?? logo.cgImage
    }

    private static func falseColor(_ image: CIImage, foreground: UIColor, background: UIColor) -> CIImage? {
        guard let filter = CIFilter(name: "CIFalseColor") else { return nil }
        filter.setValue(image, forKey: kCIInputImageKey)
        filter.setValue(CIColor(color: foreground), forKey: "inputColor0")
        filter.setValue(CIColor(color: background), forKey: "inputColor1")
        return filter.outputImage
    }

    private static func render(_ image: CIImage, to size: CGSize, background: UIColor) -> UIImage? {
        let context = CIContext(options: nil)
        guard let cgImage = context.createCGImage(image, from: image.extent) else { return nil }
        return draw(UIImage(cgImage: cgImage), to: size, background: background, quality: .none, destination: nil)
    }

    private static func draw(
        _ image: UIImage,
        to size: CGSize,
        background: UIColor,
        quality: CGInterpolationQuality,
        destination: CGRect?
    ) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            background.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            context.cgContext.interpolationQuality = quality
            image.draw(in: destination ?? CGRect(origin: .zero, size: size))
        }
    }
}

extension UIColor {
    var xyz_resolvedCGColor: CGColor {
        resolvedColor(with: UITraitCollection.current).cgColor
    }
}
