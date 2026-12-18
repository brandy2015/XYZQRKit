import UIKit

/// Isolated to the main actor so existing view-controller conformances, including XYZQRBox, stay valid in Swift 6.
@MainActor
public protocol QQScanViewControllerDelegate: AnyObject {
    func Result(_ controller: QQScanViewController, didFinishGet ScanResults: [LBXScanResult])
    func Result(_ controller: QQScanViewController)
}

public class QQScanViewController: LBXScanViewController {
    weak var Resultdelegate: QQScanViewControllerDelegate?
    var topTitle: UILabel?
    var isOpenedFlash: Bool = false
    var bottomItemsView: UIView?
    var btnPhoto: UIButton = UIButton()
    var btnFlash: UIButton = UIButton()
    var btnMyQR: UIButton = UIButton()
    var onUserDismiss: (@MainActor () -> Void)?

    override public func viewDidLoad() {
        super.viewDidLoad()
        setNeedCodeImage(needCodeImg: false)
        scanStyle?.centerUpOffset += 10
    }

    override public func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        drawBottomItems()
    }

    override public func handleCodeResult(arrayResult: [LBXScanResult]) {
        Resultdelegate?.Result(self, didFinishGet: arrayResult)
    }

    func drawBottomItems() {
        guard bottomItemsView == nil else { return }
        let yMax = view.frame.maxY - view.frame.minY
        let bar = UIView(frame: CGRect(x: 0, y: yMax - 100, width: view.frame.size.width, height: 100))
        bar.backgroundColor = UIColor(red: 0, green: 0, blue: 0, alpha: 0.8)
        bottomItemsView = bar
        view.addSubview(bar)

        let size = CGSize(width: 65, height: 87)
        btnFlash.bounds = CGRect(x: 0, y: 0, width: size.width, height: size.height)
        btnFlash.center = CGPoint(x: bar.frame.width / 2, y: bar.frame.height / 2)
        btnFlash.setImage(CodeScanBundle.image(named: "qrcode_scan_btn_flash_nor@2x"), for: .normal)
        btnFlash.addTarget(self, action: #selector(openOrCloseFlash), for: .touchUpInside)

        btnMyQR.bounds = btnFlash.bounds
        btnMyQR.center = CGPoint(x: bar.frame.width * 3 / 4, y: bar.frame.height / 2)
        btnMyQR.setImage(CodeScanBundle.image(named: "CloseBTN@2x"), for: .normal)
        btnMyQR.setImage(CodeScanBundle.image(named: "CloseBTN@2x"), for: .highlighted)
        btnMyQR.addTarget(self, action: #selector(dismissVC), for: .touchUpInside)

        bar.addSubview(btnFlash)
        bar.addSubview(btnMyQR)
    }

    @objc func openOrCloseFlash() {
        XYZResponse.feedback(.heavy)
        scanObj?.changeTorch()
        isOpenedFlash.toggle()
        let flashDown = CodeScanBundle.image(named: "qrcode_scan_btn_flash_down@2x")
        let flashNor = CodeScanBundle.image(named: "qrcode_scan_btn_flash_nor@2x")
        btnFlash.setImage(isOpenedFlash ? flashDown : flashNor, for: .normal)
    }

    @objc func dismissVC() {
        XYZResponse.feedback(.medium)
        onUserDismiss?()
        dismiss(animated: true)
    }

    private class XYZResponse: NSObject {
        enum FeedbackType { case light, medium, heavy }

        @MainActor
        static func feedback(_ style: FeedbackType) {
            let impact: UIImpactFeedbackGenerator.FeedbackStyle
            switch style {
            case .light: impact = .light
            case .medium: impact = .medium
            case .heavy: impact = .heavy
            }
            UIImpactFeedbackGenerator(style: impact).impactOccurred()
        }
    }
}
