import XCTest
import UIKit
@testable import XYZQRKit

@MainActor
final class XYZQRKitRoundTripTests: XCTestCase {
    func testQRRoundTrip() {
        let payload = "XYZQRKit-QR-\(UUID().uuidString.prefix(8))"
        let image = generatedQR(payload, size: CGSize(width: 512, height: 512))
        XCTAssertEqual(image.size, CGSize(width: 512, height: 512))
        let codes = recognized(image)
        XCTAssertEqual(codes?.first, payload)
    }

    func testBarcodeRoundTripHonorsSizeAndColors() {
        let payload = "ABC-123"
        let size = CGSize(width: 720, height: 220)
        let image = generatedBarcode(payload, size: size, foreground: .red, background: .white)
        XCTAssertEqual(image.size.width, size.width, accuracy: 0.5)
        XCTAssertEqual(image.size.height, size.height, accuracy: 0.5)
        let pixels = PixelBuffer.make(image)
        XCTAssertTrue(pixels.contains { $0.r > 180 && $0.g < 80 && $0.b < 80 })
        XCTAssertTrue(pixels.contains { $0.r > 230 && $0.g > 230 && $0.b > 230 })
        XCTAssertEqual(recognized(image)?.first, payload)
    }

    func testQRHonorsForegroundColorQuietZoneAndStyles() {
        let size = CGSize(width: 480, height: 480)
        let plain = generatedQR(
            "QUIET",
            size: size,
            foreground: .black,
            background: .blue,
            quietZone: 0
        )
        let padded = generatedQR(
            "QUIET",
            size: size,
            foreground: .black,
            background: .blue,
            quietZone: 8
        )
        let plainPixels = PixelBuffer.make(plain)
        let paddedPixels = PixelBuffer.make(padded)
        XCTAssertGreaterThan(paddedPixels.inset { !$0.isBlue }, plainPixels.inset { !$0.isBlue } + 8)
        XCTAssertTrue(PixelBuffer.make(generatedQR("RED-QR", size: size, foreground: .red, background: .white)).contains { $0.r > 180 && $0.g < 70 && $0.b < 70 })

        let dotted = generatedQR("DOT", size: CGSize(width: 840, height: 840), moduleStyle: .dot)
        XCTAssertEqual(recognized(dotted)?.first, "DOT")
        let diamond = generatedQR("DIA", size: CGSize(width: 840, height: 840), correctionLevel: .h, moduleStyle: .diamond)
        XCTAssertEqual(recognized(diamond)?.first, "DIA")
    }

    func testLogoWithBackgroundStillScans() {
        let logo = UIGraphicsImageRenderer(size: CGSize(width: 48, height: 48)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 48, height: 48))
        }
        let image = generatedQR(
            "LOGO",
            size: CGSize(width: 760, height: 760),
            logo: logo,
            logoSize: CGSize(width: 90, height: 90),
            correctionLevel: .h,
            logoBackground: .white
        )
        XCTAssertEqual(image.size, CGSize(width: 760, height: 760))
        XCTAssertEqual(recognized(image)?.first, "LOGO")
    }

    func testOrientedBarcodeAndQR() {
        let barcode = generatedBarcode("ORI128", size: CGSize(width: 860, height: 240))
        guard let original = barcode.cgImage else {
            XCTFail("Missing barcode bitmap")
            return
        }
        let turned = Self.rotatePixelsClockwise(barcode)
        XCTAssertEqual(turned.imageOrientation, .right)
        guard let normalized = XYZBarcodeRecognizer.normalizedCGImage(from: turned) else {
            XCTFail("Normalization failed")
            return
        }
        XCTAssertEqual(normalized.width, original.width)
        XCTAssertEqual(normalized.height, original.height)
        XCTAssertEqual(recognized(turned)?.first, "ORI128")

        let qr = generatedQR("ORI-QR", size: CGSize(width: 420, height: 420))
        guard let qrCG = qr.cgImage else {
            XCTFail("Missing QR bitmap")
            return
        }
        let upsideDown = UIImage(cgImage: qrCG, scale: qr.scale, orientation: .down)
        XCTAssertEqual(recognized(upsideDown)?.first, "ORI-QR")
    }

    func testEmptyInputAndFailureReturnNil() {
        let emptyQR = expectation(description: "empty qr")
        "".StringToQR(logoImg: nil, logosize: nil) { image in
            XCTAssertNil(image)
            emptyQR.fulfill()
        }
        let emptyBarcode = expectation(description: "empty barcode")
        "".StringToBarCode(size: CGSize(width: 200, height: 80)) { image in
            XCTAssertNil(image)
            emptyBarcode.fulfill()
        }
        let emptyImage = expectation(description: "empty image")
        UIImage().ScanQRToString { codes in
            XCTAssertNil(codes)
            emptyImage.fulfill()
        }
        let blank = UIGraphicsImageRenderer(size: CGSize(width: 80, height: 80)).image { context in
            UIColor.gray.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 80, height: 80))
        }
        let failed = expectation(description: "blank")
        blank.ScanQRToString { codes in
            XCTAssertNil(codes)
            failed.fulfill()
        }
        wait(for: [emptyQR, emptyBarcode, emptyImage, failed], timeout: 5)
    }

    func testAsyncRoundTrip() async {
        let payload = "ASYNC-QR"
        let image = await payload.StringToQR(size: CGSize(width: 480, height: 480), logoImg: nil, logosize: nil)
        let codes = await image?.ScanQRToString()
        XCTAssertEqual(codes?.first, payload)
        let barcode = await "ASYNC-128".StringToBarCode(size: CGSize(width: 700, height: 200))
        let barcodeCodes = await barcode?.ScanQRToString()
        XCTAssertEqual(barcodeCodes?.first, "ASYNC-128")
    }

    func testGIFTempFileIsRemoved() throws {
        let data = Data("xyzqrkit".utf8)
        let url = try XYZGIFTempFile.write(data)
        XCTAssertTrue(url.path.hasPrefix(FileManager.default.temporaryDirectory.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XYZGIFTempFile.cleanup(url)
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))

        let before = try gifTempCount()
        let finished = expectation(description: "gif")
        Data([0x00, 0x01, 0x02]).GIFToQR(WithString: "nope", icon: nil) { gif, file in
            XCTAssertNil(gif)
            XCTAssertNil(file)
            finished.fulfill()
        }
        wait(for: [finished], timeout: 5)
        XCTAssertEqual(try gifTempCount(), before)
    }

    private func generatedQR(
        _ payload: String,
        size: CGSize,
        foreground: UIColor = .black,
        background: UIColor = .white,
        logo: UIImage? = nil,
        logoSize: CGSize? = nil,
        correctionLevel: XYZQRCorrectionLevel = .h,
        quietZone: Int = 0,
        moduleStyle: XYZQRModuleStyle = .square,
        logoBackground: UIColor? = nil
    ) -> UIImage {
        let finished = expectation(description: payload)
        var output: UIImage?
        payload.StringToQR(
            size: size,
            QRColor: foreground,
            BackColor: background,
            logoImg: logo,
            logosize: logoSize,
            correctionLevel: correctionLevel,
            quietZone: quietZone,
            moduleStyle: moduleStyle,
            logoBackground: logoBackground
        ) { image in
            output = image
            finished.fulfill()
        }
        wait(for: [finished], timeout: 10)
        guard let output else {
            XCTFail("QR generation returned nil for \(payload)")
            return UIImage()
        }
        return output
    }

    private func generatedBarcode(
        _ payload: String,
        size: CGSize,
        foreground: UIColor = .black,
        background: UIColor = .white
    ) -> UIImage {
        let finished = expectation(description: payload)
        var output: UIImage?
        payload.StringToBarCode(size: size, BarCodeColor: foreground, BarBackColor: background) { image in
            output = image
            finished.fulfill()
        }
        wait(for: [finished], timeout: 10)
        guard let output else {
            XCTFail("Barcode generation returned nil for \(payload)")
            return UIImage()
        }
        return output
    }

    private func recognized(_ image: UIImage) -> [String]? {
        let finished = expectation(description: "recognize")
        var output: [String]?
        image.ScanQRToString { codes in
            output = codes
            finished.fulfill()
        }
        wait(for: [finished], timeout: 15)
        return output
    }

    private func gifTempCount() throws -> Int {
        let urls = try FileManager.default.contentsOfDirectory(
            at: FileManager.default.temporaryDirectory,
            includingPropertiesForKeys: nil
        )
        return urls.filter { $0.lastPathComponent.hasPrefix("XYZQRKit-") && $0.pathExtension == "gif" }.count
    }

    private static func rotatePixelsClockwise(_ image: UIImage) -> UIImage {
        guard let cgImage = image.cgImage else { return image }
        let width = cgImage.width
        let height = cgImage.height
        guard let context = CGContext(
            data: nil,
            width: height,
            height: width,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }
        context.translateBy(x: CGFloat(height), y: 0)
        context.rotate(by: .pi / 2)
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let rotated = context.makeImage() else { return image }
        return UIImage(cgImage: rotated, scale: image.scale == 0 ? 1 : image.scale, orientation: .right)
    }
}

private struct RGBA {
    var r: UInt8
    var g: UInt8
    var b: UInt8
    var a: UInt8
    var isBlue: Bool { r < 40 && g < 40 && b > 200 }
}

private struct PixelBuffer {
    var pixels: [RGBA]
    var width: Int
    var height: Int

    static func make(_ image: UIImage) -> PixelBuffer {
        guard let cgImage = image.cgImage else { return PixelBuffer(pixels: [], width: 0, height: 0) }
        let width = cgImage.width
        let height = cgImage.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let drew = data.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(
                data: raw.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.translateBy(x: 0, y: CGFloat(height))
            context.scaleBy(x: 1, y: -1)
            context.interpolationQuality = .none
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drew else { return PixelBuffer(pixels: [], width: 0, height: 0) }
        var pixels: [RGBA] = []
        pixels.reserveCapacity(width * height)
        var index = 0
        while index + 3 < data.count {
            pixels.append(RGBA(r: data[index], g: data[index + 1], b: data[index + 2], a: data[index + 3]))
            index += 4
        }
        return PixelBuffer(pixels: pixels, width: width, height: height)
    }

    func contains(where match: (RGBA) -> Bool) -> Bool {
        pixels.contains(where: match)
    }

    func inset(where isContent: (RGBA) -> Bool) -> Int {
        guard width > 0, height > 0 else { return 0 }
        var minX = width
        var minY = height
        var maxX = 0
        var maxY = 0
        var found = false
        for y in 0..<height {
            for x in 0..<width where isContent(pixels[y * width + x]) {
                found = true
                minX = min(minX, x)
                minY = min(minY, y)
                maxX = max(maxX, x)
                maxY = max(maxY, y)
            }
        }
        guard found else { return 0 }
        return min(minX, minY, width - 1 - maxX, height - 1 - maxY)
    }
}
