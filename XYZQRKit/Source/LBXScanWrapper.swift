import UIKit
import AVFoundation

public struct LBXScanResult {
    public var strScanned: String? = ""
    public var imgScanned: UIImage?
    public var strBarCodeType: String? = ""
    public var arrayCorner: [AnyObject]?

    public init(str: String?, img: UIImage?, barCodeType: String?, corner: [AnyObject]?) {
        self.strScanned = str
        self.imgScanned = img
        self.strBarCodeType = barCodeType
        self.arrayCorner = corner
    }
}

final class XYZCaptureSessionBox: @unchecked Sendable {
    let session = AVCaptureSession()
    let output = AVCaptureMetadataOutput()
    let queue = DispatchQueue(label: "com.brandy2015.XYZQRKit.capture")
    let device = AVCaptureDevice.default(for: .video)
    private let state = NSLock()
    private var needsScan = true

    func setNeedsScan(_ value: Bool) {
        state.lock()
        needsScan = value
        state.unlock()
    }

    func getNeedsScan() -> Bool {
        state.lock()
        defer { state.unlock() }
        return needsScan
    }

    func configure(objectTypes: [AVMetadataObject.ObjectType], cropRect: CGRect) {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        guard let device else { return }
        do {
            let deviceInput = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(deviceInput) {
                session.addInput(deviceInput)
            }
        } catch {
            print("AVCaptureDeviceInput(): \(error)")
            return
        }
        if session.canAddOutput(output) {
            session.addOutput(output)
        }
        if session.canSetSessionPreset(.high) {
            session.sessionPreset = .high
        }
        let available = output.availableMetadataObjectTypes
        let filtered = objectTypes.filter { available.contains($0) }
        output.metadataObjectTypes = filtered.isEmpty ? available : filtered
        if !cropRect.equalTo(.zero) {
            output.rectOfInterest = cropRect
        }
        guard device.isFocusPointOfInterestSupported, device.isFocusModeSupported(.continuousAutoFocus) else { return }
        do {
            try device.lockForConfiguration()
            device.focusMode = .continuousAutoFocus
            device.unlockForConfiguration()
        } catch {
            print("device.lockForConfiguration(): \(error)")
        }
    }

    func startOnQueue() {
        setNeedsScan(true)
        guard !session.inputs.isEmpty, !session.isRunning else { return }
        session.startRunning()
    }

    func stopOnQueue() {
        setNeedsScan(false)
        guard session.isRunning else { return }
        session.stopRunning()
    }
}

open class LBXScanWrapper: NSObject, AVCaptureMetadataOutputObjectsDelegate {
    let box = XYZCaptureSessionBox()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var successBlock: ([LBXScanResult]) -> Void
    private var isNeedScanResult: Bool {
        get { box.getNeedsScan() }
        set { box.setNeedsScan(newValue) }
    }

    @MainActor
    init(
        videoPreView: UIView,
        objType: [AVMetadataObject.ObjectType] = [.qr],
        isCaptureImg _: Bool,
        cropRect: CGRect = .zero,
        success: @escaping ([LBXScanResult]) -> Void
    ) {
        successBlock = success
        super.init()
        let types = objType
        let rect = cropRect
        let sessionBox = box
        sessionBox.queue.sync {
            sessionBox.configure(objectTypes: types, cropRect: rect)
        }
        box.output.setMetadataObjectsDelegate(self, queue: .main)
        installPreview(on: videoPreView)
    }

    public func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard isNeedScanResult else { return }
        isNeedScanResult = false
        var results: [LBXScanResult] = []
        for object in metadataObjects {
            guard let code = object as? AVMetadataMachineReadableCodeObject else { continue }
            let corners: [AnyObject] = code.corners.map { point in
                ["X": Float(point.x), "Y": Float(point.y)] as NSDictionary
            }
            results.append(LBXScanResult(str: code.stringValue, img: nil, barCodeType: code.type.rawValue, corner: corners))
        }
        guard !results.isEmpty else {
            isNeedScanResult = true
            return
        }
        stop()
        successBlock(results)
    }

    func start() {
        let box = box
        box.queue.async {
            box.startOnQueue()
        }
    }

    func stop() {
        box.setNeedsScan(false)
        let box = box
        box.queue.async {
            box.stopOnQueue()
        }
    }

    @available(*, deprecated, message: "AVCaptureStillImageOutput was removed. Scan results come from AVCaptureMetadataOutput.")
    open func captureImage() {
        stop()
        successBlock([])
    }

    open func connectionWithMediaType(mediaType: AVMediaType, connections: [AnyObject]) -> AVCaptureConnection? {
        for connection in connections {
            guard let connection = connection as? AVCaptureConnection else { continue }
            for port in connection.inputPorts where port.mediaType == mediaType {
                return connection
            }
        }
        return nil
    }

    open func changeScanRect(cropRect: CGRect) {
        let box = box
        box.queue.async {
            box.stopOnQueue()
            box.output.rectOfInterest = cropRect
            box.startOnQueue()
        }
    }

    open func changeScanType(objType: [AVMetadataObject.ObjectType]) {
        let box = box
        box.queue.async {
            let available = box.output.availableMetadataObjectTypes
            let filtered = objType.filter { available.contains($0) }
            box.output.metadataObjectTypes = filtered.isEmpty ? available : filtered
        }
    }

    open func isGetFlash() -> Bool {
        guard let device = box.device else { return false }
        return device.hasFlash && device.hasTorch
    }

    open func setTorch(torch: Bool) {
        let box = box
        box.queue.sync {
            guard let device = box.device, device.hasTorch else { return }
            do {
                try device.lockForConfiguration()
                device.torchMode = torch ? .on : .off
                device.unlockForConfiguration()
            } catch {
                print("device.lockForConfiguration(): \(error)")
            }
        }
    }

    open func changeTorch() {
        let box = box
        box.queue.sync {
            guard let device = box.device, device.hasTorch else { return }
            do {
                try device.lockForConfiguration()
                let turnOn = device.torchMode != .on
                device.torchMode = turnOn ? .on : .off
                device.unlockForConfiguration()
            } catch {
                print("device.lockForConfiguration(): \(error)")
            }
        }
    }

    static func defaultMetaDataObjectTypes() -> [AVMetadataObject.ObjectType] {
        [
            .qr, .upce, .code39, .code39Mod43, .ean13, .ean8, .code93,
            .code128, .pdf417, .aztec, .interleaved2of5, .itf14, .dataMatrix
        ]
    }

    static public func recognizeQRImage(image: UIImage) -> [LBXScanResult] {
        guard let codes = XYZBarcodeRecognizer.codes(in: image) else { return [] }
        return codes.map { code in
            LBXScanResult(str: code.value, img: image, barCodeType: code.symbology, corner: nil)
        }
    }

    static public func createCode(
        codeType: String,
        codeString: String,
        size: CGSize,
        qrColor: UIColor,
        bkColor: UIColor
    ) -> UIImage? {
        XYZQRCodeMaking.ciCode(
            codeType: codeType,
            content: codeString,
            size: size,
            foreground: qrColor,
            background: bkColor,
            correctionLevel: "H"
        )
    }

    static public func createCode128(
        codeString: String,
        size: CGSize,
        qrColor: UIColor,
        bkColor: UIColor,
        quietSpace: CGFloat = 7
    ) -> UIImage? {
        XYZQRCodeMaking.barcodeImage(
            content: codeString,
            size: size,
            foreground: qrColor,
            background: bkColor,
            quietSpace: quietSpace
        )
    }

    static func getConcreteCodeImage(srcCodeImage: UIImage, codeResult: LBXScanResult) -> UIImage? {
        let rect = getConcreteCodeRectFromImage(srcCodeImage: srcCodeImage, codeResult: codeResult)
        guard !rect.isEmpty, let image = imageByCroppingWithStyle(srcImg: srcCodeImage, rect: rect) else { return nil }
        return imageRotation(image: image, orientation: .right)
    }

    static public func getConcreteCodeImage(srcCodeImage: UIImage, rect: CGRect) -> UIImage? {
        guard !rect.isEmpty, let image = imageByCroppingWithStyle(srcImg: srcCodeImage, rect: rect) else { return nil }
        return imageRotation(image: image, orientation: .right)
    }

    static public func getConcreteCodeRectFromImage(srcCodeImage: UIImage, codeResult: LBXScanResult) -> CGRect {
        guard let corner = codeResult.arrayCorner as? [[String: Float]], corner.count >= 4 else { return .zero }
        func ratio(_ index: Int, _ key: String) -> CGFloat {
            CGFloat(corner[index][key] ?? 0)
        }
        let xMinLeft = min(ratio(0, "X"), ratio(3, "X"))
        let xMaxRight = max(ratio(1, "X"), ratio(2, "X"))
        let yMinTop = min(ratio(0, "Y"), ratio(1, "Y"))
        let yMaxBottom = max(ratio(3, "Y"), ratio(2, "Y"))
        let imgW = srcCodeImage.size.width
        let imgH = srcCodeImage.size.height
        return CGRect(
            x: xMinLeft * imgH,
            y: yMinTop * imgW,
            width: (xMaxRight - xMinLeft) * imgH,
            height: (yMaxBottom - yMinTop) * imgW
        )
    }

    static public func addImageLogo(srcImg: UIImage, logoImg: UIImage, logoSize: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = srcImg.scale == 0 ? 1 : srcImg.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: srcImg.size, format: format)
        return renderer.image { _ in
            srcImg.draw(in: CGRect(origin: .zero, size: srcImg.size))
            let rect = CGRect(
                x: srcImg.size.width / 2 - logoSize.width / 2,
                y: srcImg.size.height / 2 - logoSize.height / 2,
                width: logoSize.width,
                height: logoSize.height
            )
            logoImg.draw(in: rect)
        }
    }

    static func resizeImage(image: UIImage, quality: CGInterpolationQuality, rate: CGFloat) -> UIImage? {
        let width = image.size.width * rate
        let height = image.size.height * rate
        guard width > 0, height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale == 0 ? 1 : image.scale
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
        return renderer.image { context in
            context.cgContext.interpolationQuality = quality
            image.draw(in: CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    static func imageByCroppingWithStyle(srcImg: UIImage, rect: CGRect) -> UIImage? {
        guard let imagePart = srcImg.cgImage?.cropping(to: rect) else { return nil }
        return UIImage(cgImage: imagePart, scale: srcImg.scale, orientation: srcImg.imageOrientation)
    }

    static func imageRotation(image: UIImage, orientation: UIImage.Orientation) -> UIImage {
        guard let cgImage = image.cgImage else { return image }
        var rotate: Double = 0
        var rect: CGRect
        var translateX: CGFloat = 0
        var translateY: CGFloat = 0
        var scaleX: CGFloat = 1
        var scaleY: CGFloat = 1
        switch orientation {
        case .left:
            rotate = .pi / 2
            rect = CGRect(x: 0, y: 0, width: image.size.height, height: image.size.width)
            translateX = 0
            translateY = -rect.size.width
            if rect.width > 0, rect.height > 0 {
                scaleY = rect.size.width / rect.size.height
                scaleX = rect.size.height / rect.size.width
            }
        case .right:
            rotate = 3 * .pi / 2
            rect = CGRect(x: 0, y: 0, width: image.size.height, height: image.size.width)
            translateX = -rect.size.height
            translateY = 0
            if rect.width > 0, rect.height > 0 {
                scaleY = rect.size.width / rect.size.height
                scaleX = rect.size.height / rect.size.width
            }
        case .down:
            rotate = .pi
            rect = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
            translateX = -rect.size.width
            translateY = -rect.size.height
        default:
            rotate = 0
            rect = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
        }
        guard rect.width > 0, rect.height > 0 else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale == 0 ? 1 : image.scale
        let renderer = UIGraphicsImageRenderer(size: rect.size, format: format)
        return renderer.image { context in
            let cg = context.cgContext
            cg.translateBy(x: 0, y: rect.size.height)
            cg.scaleBy(x: 1, y: -1)
            cg.rotate(by: CGFloat(rotate))
            cg.translateBy(x: translateX, y: translateY)
            cg.scaleBy(x: scaleX, y: scaleY)
            cg.draw(cgImage, in: CGRect(x: 0, y: 0, width: rect.size.width, height: rect.size.height))
        }
    }

    deinit {
        let sessionBox = box
        sessionBox.queue.async {
            sessionBox.stopOnQueue()
        }
    }

    @MainActor
    func updatePreviewFrame(to bounds: CGRect) {
        previewLayer?.frame = bounds
    }

    @MainActor
    private func installPreview(on view: UIView) {
        let layer = AVCaptureVideoPreviewLayer(session: box.session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.insertSublayer(layer, at: 0)
        previewLayer = layer
    }
}
