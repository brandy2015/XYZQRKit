import UIKit
import AVFoundation
import Vision
import CoreImage

struct XYZRecognizedCode: Sendable {
    var value: String
    var symbology: String
}

enum XYZBarcodeRecognizer {
    static func strings(in image: UIImage) -> [String]? {
        let codes = codes(in: image)
        guard let codes, !codes.isEmpty else { return nil }
        return codes.map(\.value)
    }

    static func codes(in image: UIImage) -> [XYZRecognizedCode]? {
        guard image.size.width > 1, image.size.height > 1,
              let cgImage = normalizedCGImage(from: image) else { return nil }
        if let vision = visionCodes(in: cgImage), !vision.isEmpty {
            return vision
        }
        if let legacy = detectorCodes(in: cgImage), !legacy.isEmpty {
            return legacy
        }
        return nil
    }

    /// Redraws `image` so the returned bitmap matches the oriented display.
    static func normalizedCGImage(from image: UIImage) -> CGImage? {
        if image.imageOrientation == .up, let cgImage = image.cgImage {
            return cgImage
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale == 0 ? 1 : image.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        return rendered.cgImage
    }

    private static func visionCodes(in cgImage: CGImage) -> [XYZRecognizedCode]? {
        // Newer Vision revisions can miss Code 128 on this simulator, while revision 1 reads it.
        // Try the default revision first, then fall back to revision 1 when nothing is found.
        var revisions: [Int] = [VNDetectBarcodesRequest.defaultRevision]
        if VNDetectBarcodesRequest.supportedRevisions.contains(1),
           !revisions.contains(1) {
            revisions.append(1)
        }
        for revision in revisions {
            let request = VNDetectBarcodesRequest()
            request.revision = revision
            request.symbologies = [
                .qr, .aztec, .code128, .code39, .code93, .dataMatrix,
                .ean8, .ean13, .pdf417, .upce, .itf14
            ]
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continue
            }
            let observations = request.results ?? []
            var seen = Set<String>()
            var codes: [XYZRecognizedCode] = []
            for observation in observations {
                guard let value = observation.payloadStringValue, !value.isEmpty else { continue }
                let key = observation.symbology.rawValue + "\u{0}" + value
                guard seen.insert(key).inserted else { continue }
                codes.append(XYZRecognizedCode(value: value, symbology: observation.symbology.rawValue))
            }
            if !codes.isEmpty {
                return codes
            }
        }
        return nil
    }

    private static func detectorCodes(in cgImage: CGImage) -> [XYZRecognizedCode]? {
        let ciImage = CIImage(cgImage: cgImage)
        guard let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        ) else { return nil }
        let features = detector.features(in: ciImage, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        let codes = features.compactMap { feature -> XYZRecognizedCode? in
            guard let qr = feature as? CIQRCodeFeature,
                  let value = qr.messageString,
                  !value.isEmpty else { return nil }
            return XYZRecognizedCode(value: value, symbology: AVMetadataObject.ObjectType.qr.rawValue)
        }
        return codes.isEmpty ? nil : codes
    }
}

/// Carries a picked image onto the main actor without capturing a view controller in a sendable photo callback.
final class XYZPickedImage: @unchecked Sendable {
    private let handler: @MainActor (UIImage?) -> Void

    init(_ handler: @escaping @MainActor (UIImage?) -> Void) {
        self.handler = handler
    }

    func deliver(_ object: Any?) {
        let source = object as? UIImage
        let data = source?.pngData() ?? source?.jpegData(compressionQuality: 0.95)
        Task { @MainActor in
            let image = data.flatMap { UIImage(data: $0) }
            self.handler(image)
        }
    }
}
