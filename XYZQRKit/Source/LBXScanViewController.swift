import UIKit
import AVFoundation
import PhotosUI

@MainActor public protocol LBXScanViewControllerDelegate: AnyObject {
    func scanFinished(scanResult: LBXScanResult, error: String?)
}

@MainActor
public protocol QRRectDelegate {
    func drawwed()
}

open class LBXScanViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate {
    open weak var scanResultDelegate: LBXScanViewControllerDelegate?
    open var delegate: (any QRRectDelegate)?
    open var scanObj: LBXScanWrapper?
    open var scanStyle: LBXScanViewStyle? = LBXScanViewStyle()
    open var qRScanView: LBXScanView?
    open var isOpenInterestRect = false
    public var arrayCodeType: [AVMetadataObject.ObjectType]?
    public var isNeedCodeImage = false
    public var readyString: String = "loading"
    private var photoDelivery: XYZPickedImage?

    override open func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        edgesForExtendedLayout = []
    }

    open func setNeedCodeImage(needCodeImg: Bool) {
        isNeedCodeImage = needCodeImg
    }

    open func setOpenInterestRect(isOpen: Bool) {
        isOpenInterestRect = isOpen
    }

    override open func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        drawScanView()
        perform(#selector(startScan), with: nil, afterDelay: 0.3)
    }

    override open func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        scanObj?.updatePreviewFrame(to: view.bounds)
    }

    @objc open func startScan() {
        if scanObj == nil {
            let style = scanStyle ?? LBXScanViewStyle()
            var cropRect = CGRect.zero
            if isOpenInterestRect {
                cropRect = LBXScanView.getScanRectWithPreView(preView: view, style: style)
            }
            let types = arrayCodeType ?? [.qr, .ean13, .code128]
            scanObj = LBXScanWrapper(
                videoPreView: view,
                objType: types,
                isCaptureImg: isNeedCodeImage,
                cropRect: cropRect,
                success: { [weak self] arrayResult in
                    guard let self else { return }
                    self.qRScanView?.stopScanAnimation()
                    self.handleCodeResult(arrayResult: arrayResult)
                }
            )
        }
        qRScanView?.deviceStopReadying()
        qRScanView?.startScanAnimation()
        scanObj?.start()
    }

    open func drawScanView() {
        if qRScanView == nil {
            qRScanView = LBXScanView(frame: view.frame, vstyle: scanStyle ?? LBXScanViewStyle())
            if let qRScanView {
                view.addSubview(qRScanView)
            }
            delegate?.drawwed()
        }
        qRScanView?.deviceStartReadying(readyStr: readyString)
    }

    open func handleCodeResult(arrayResult: [LBXScanResult]) {
        guard let result = arrayResult.first else { return }
        if let delegate = scanResultDelegate {
            navigationController?.popViewController(animated: true)
            delegate.scanFinished(scanResult: result, error: nil)
        } else {
            for item in arrayResult {
                print(item.strScanned ?? "")
            }
            showMsgX(title: result.strBarCodeType, message: result.strScanned)
        }
    }

    override open func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        NSObject.cancelPreviousPerformRequests(withTarget: self)
        qRScanView?.stopScanAnimation()
        scanObj?.stop()
    }

    open func openPhotoAlbum() {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    public func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
            showFailure()
            return
        }
        let delivery = XYZPickedImage { [weak self] image in
            self?.handlePicked(image)
        }
        photoDelivery = delivery
        provider.loadObject(ofClass: UIImage.self) { object, _ in
            delivery.deliver(object)
        }
    }

    public func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        picker.dismiss(animated: true)
        let image = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage)
        handlePicked(image)
    }

    private func handlePicked(_ image: UIImage?) {
        guard let image else {
            showFailure()
            return
        }
        let arrayResult = LBXScanWrapper.recognizeQRImage(image: image)
        guard !arrayResult.isEmpty else {
            showFailure()
            return
        }
        handleCodeResult(arrayResult: arrayResult)
    }

    private func showFailure() {
        showMsgX(title: nil, message: NSLocalizedString("Identify failed", comment: "Identify failed"))
    }

    private func showMsgX(title: String?, message: String?) {
        let alertController = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: "OK"), style: .default))
        present(alertController, animated: true)
    }
}
