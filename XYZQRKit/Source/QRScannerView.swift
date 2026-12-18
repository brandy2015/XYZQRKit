import SwiftUI

public struct QRScannerView: UIViewControllerRepresentable {
    public var onResult: @MainActor ([LBXScanResult]) -> Void
    public var onDismiss: @MainActor () -> Void

    public init(
        onResult: @escaping @MainActor ([LBXScanResult]) -> Void,
        onDismiss: @escaping @MainActor () -> Void = {}
    ) {
        self.onResult = onResult
        self.onDismiss = onDismiss
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(onResult: onResult, onDismiss: onDismiss)
    }

    public func makeUIViewController(context: Context) -> QQScanViewController {
        let controller = QQScanViewController()
        controller.Resultdelegate = context.coordinator
        let coordinator = context.coordinator
        controller.onUserDismiss = {
            coordinator.dismissed()
        }
        var style = LBXScanViewStyle()
        style.colorAngle = UIColor(red: 1, green: 144.0 / 255.0, blue: 32.0 / 255.0, alpha: 0.9)
        style.animationImage = CodeScanBundle.image(named: "qrcode_scan_light_green@2x")
        controller.scanStyle = style
        return controller
    }

    public func updateUIViewController(_ uiViewController: QQScanViewController, context: Context) {
        context.coordinator.onResult = onResult
        context.coordinator.onDismiss = onDismiss
        uiViewController.Resultdelegate = context.coordinator
    }

    @MainActor
    public final class Coordinator: NSObject, QQScanViewControllerDelegate {
        var onResult: @MainActor ([LBXScanResult]) -> Void
        var onDismiss: @MainActor () -> Void

        init(
            onResult: @escaping @MainActor ([LBXScanResult]) -> Void,
            onDismiss: @escaping @MainActor () -> Void
        ) {
            self.onResult = onResult
            self.onDismiss = onDismiss
        }

        public func Result(_ controller: QQScanViewController, didFinishGet ScanResults: [LBXScanResult]) {
            onResult(ScanResults)
        }

        public func Result(_ controller: QQScanViewController) {
            onDismiss()
        }

        func dismissed() {
            onDismiss()
        }
    }
}
