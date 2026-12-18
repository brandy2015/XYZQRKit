import SwiftUI
import PhotosUI

public struct QRImageDecoder: View {
    private let showsPicker: Bool
    @State private var image: UIImage?
    @State private var codes: [String]?
    @State private var didFinish = false
    @State private var decodeToken = 0
    @State private var pickerItem: PhotosPickerItem?

    public init(image: UIImage) {
        showsPicker = false
        _image = State(initialValue: image)
    }

    public init() {
        showsPicker = true
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showsPicker {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Text("从相册选择")
                }
            }
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            }
            if let codes, !codes.isEmpty {
                ForEach(Array(codes.enumerated()), id: \.offset) { _, code in
                    Text(code)
                        .textSelection(.enabled)
                }
            } else if didFinish {
                Text("未识别到码")
            } else if image != nil {
                ProgressView()
            }
        }
        .task(id: decodeToken) {
            await decodeCurrent()
        }
        .onChange(of: pickerItem) { _, item in
            Task { await load(item) }
        }
    }

    public static func decode(_ image: UIImage) async -> [String]? {
        await image.ScanQRToString()
    }

    private func decodeCurrent() async {
        guard let image else { return }
        codes = await image.ScanQRToString()
        didFinish = true
    }

    private func load(_ item: PhotosPickerItem?) async {
        guard let item, let data = try? await item.loadTransferable(type: Data.self),
              let loaded = UIImage(data: data) else { return }
        image = loaded
        codes = nil
        didFinish = false
        decodeToken += 1
    }
}
