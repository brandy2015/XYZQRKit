import UIKit
import EFQRCode
import Photos

public class XYZQRKit: NSObject {}

public extension UIImage {
    func ScanQRToString(completion: @escaping (_ BackData: [String]?) -> Void) {
        completion(XYZBarcodeRecognizer.strings(in: self))
    }

    func ScanQRToString() async -> [String]? {
        XYZBarcodeRecognizer.strings(in: self)
    }

    func ImgToQR(WithString: String, icon: UIImage?, completion: @escaping (_ BackQR: UIImage?) -> Void) {
        completion(watermarkQR(WithString: WithString, icon: icon))
    }

    func ImgToQR(WithString: String, icon: UIImage?) async -> UIImage? {
        watermarkQR(WithString: WithString, icon: icon)
    }

    private func watermarkQR(WithString: String, icon: UIImage?) -> UIImage? {
        guard !WithString.isEmpty,
              let cgImage = EFQRCode.generate(for: WithString, watermark: self.cgImage, icon: icon?.cgImage) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    func savePicOrGIFToAlbum() {
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAsset(from: self)
            request.creationDate = Date()
        }) { success, error in
            if success {
                print("保存成功")
            } else {
                print("保存失败：", error?.localizedDescription ?? "unknown")
            }
        }
    }
}

public extension Data {
    func GIFToQR(WithString: String, icon: UIImage?, completion: @escaping (_ GIFData: Data?, _ GIfURL: URL?) -> Void) {
        let (data, url) = Self.makeGIFQR(from: self, content: WithString, icon: icon)
        completion(data, url)
        XYZGIFTempFile.cleanup(url)
    }

    func GIFToQR(WithString: String, icon: UIImage?) async -> Data? {
        let (data, url) = Self.makeGIFQR(from: self, content: WithString, icon: icon)
        XYZGIFTempFile.cleanup(url)
        return data
    }

    private static func makeGIFQR(from gif: Data, content: String, icon: UIImage?) -> (Data?, URL?) {
        guard !content.isEmpty else { return (nil, nil) }
        let generator = EFQRCodeGenerator(content: content)
        generator.withIcon(icon?.cgImage, size: nil)
        guard let qrcodeData = EFQRCode.generateGIF(using: generator, withWatermarkGIF: gif, delay: 1, loopCount: 5, useMultipleThreads: false) else {
            return (nil, nil)
        }
        do {
            let url = try XYZGIFTempFile.write(qrcodeData)
            return (qrcodeData, url)
        } catch {
            return (nil, nil)
        }
    }
}

public extension String {
    func StringToQR(
        size: CGSize = CGSize(width: 1024, height: 1024),
        QRColor: UIColor = UIColor.black,
        BackColor: UIColor = UIColor.white,
        logoImg: UIImage?,
        logosize: CGSize?,
        correctionLevel: XYZQRCorrectionLevel = .h,
        quietZone: Int = 0,
        moduleStyle: XYZQRModuleStyle = .square,
        logoBackground: UIColor? = nil,
        completion: @escaping (_ BackQR: UIImage?) -> Void
    ) {
        completion(makeQR(size: size, QRColor: QRColor, BackColor: BackColor, logoImg: logoImg, logosize: logosize, correctionLevel: correctionLevel, quietZone: quietZone, moduleStyle: moduleStyle, logoBackground: logoBackground))
    }

    func StringToQR(
        size: CGSize = CGSize(width: 1024, height: 1024),
        QRColor: UIColor = UIColor.black,
        BackColor: UIColor = UIColor.white,
        logoImg: UIImage?,
        logosize: CGSize?,
        correctionLevel: XYZQRCorrectionLevel = .h,
        quietZone: Int = 0,
        moduleStyle: XYZQRModuleStyle = .square,
        logoBackground: UIColor? = nil
    ) async -> UIImage? {
        makeQR(size: size, QRColor: QRColor, BackColor: BackColor, logoImg: logoImg, logosize: logosize, correctionLevel: correctionLevel, quietZone: quietZone, moduleStyle: moduleStyle, logoBackground: logoBackground)
    }

    func StringToBarCode(
        size: CGSize,
        BarCodeColor: UIColor = .black,
        BarBackColor: UIColor = .white,
        quietSpace: CGFloat = 7,
        completion: @escaping (_ BackQR: UIImage?) -> Void
    ) {
        completion(LBXScanWrapper.createCode128(codeString: self, size: size, qrColor: BarCodeColor, bkColor: BarBackColor, quietSpace: quietSpace))
    }

    func StringToBarCode(
        size: CGSize,
        BarCodeColor: UIColor = .black,
        BarBackColor: UIColor = .white,
        quietSpace: CGFloat = 7
    ) async -> UIImage? {
        LBXScanWrapper.createCode128(codeString: self, size: size, qrColor: BarCodeColor, bkColor: BarBackColor, quietSpace: quietSpace)
    }

    private func makeQR(
        size: CGSize,
        QRColor: UIColor,
        BackColor: UIColor,
        logoImg: UIImage?,
        logosize: CGSize?,
        correctionLevel: XYZQRCorrectionLevel,
        quietZone: Int,
        moduleStyle: XYZQRModuleStyle,
        logoBackground: UIColor?
    ) -> UIImage? {
        XYZQRCodeMaking.qrImage(
            content: self,
            size: size,
            foreground: QRColor,
            background: BackColor,
            logo: logoImg,
            logoSize: logosize,
            correctionLevel: correctionLevel,
            quietZone: quietZone,
            moduleStyle: moduleStyle,
            logoBackground: logoBackground
        )
    }
}

public extension URL {
    func savePicOrGIFToAlbum() {
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: self)
            request?.creationDate = Date()
        }) { success, error in
            if success {
                print("保存成功")
            } else {
                print("保存失败：", error?.localizedDescription ?? "unknown")
            }
        }
    }

    func saveVideoToAlbum() {
        PHPhotoLibrary.shared().performChanges({
            let request = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: self)
            request?.creationDate = Date()
        }) { success, error in
            if success {
                print("保存成功")
            } else {
                print("保存失败：", error?.localizedDescription ?? "unknown")
            }
        }
    }
}

public extension UIImageView {
    func addLongPressToSave() {
        let gesture = UILongPressGestureRecognizer(target: self, action: #selector(longPress(_:)))
        isUserInteractionEnabled = true
        addGestureRecognizer(gesture)
    }

    @objc func longPress(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began:
            XYZResponse.feedback(.heavy)
        case .ended:
            XYZResponse.feedback(.heavy)
            guard let image = self.image else { return }
            image.savePicOrGIFToAlbum()
        default:
            break
        }
    }

    private class XYZResponse: NSObject {
        public enum FeedbackType: Int { case light, medium, heavy, success, warning, error, none }

        @MainActor
        public static func feedback(_ style: FeedbackType) {
            let notification = UINotificationFeedbackGenerator()
            switch style {
            case .light:
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            case .medium:
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            case .heavy:
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            case .success:
                notification.notificationOccurred(.success)
            case .warning:
                notification.notificationOccurred(.warning)
            case .error:
                notification.notificationOccurred(.error)
            case .none:
                break
            }
        }
    }
}
