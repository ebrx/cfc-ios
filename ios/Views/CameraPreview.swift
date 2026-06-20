import SwiftUI
import AVFoundation
import UIKit

class CameraPreviewVC: UIViewController {
    var session: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let session else { return }

        if previewLayer == nil {
            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            view.layer.addSublayer(layer)
            previewLayer = layer
        }
        previewLayer?.frame = view.bounds
    }
}

struct CameraPreview: UIViewControllerRepresentable {
    let session: AVCaptureSession

    func makeUIViewController(context: Context) -> CameraPreviewVC {
        let vc = CameraPreviewVC()
        vc.session = session
        return vc
    }

    func updateUIViewController(_ uiVC: CameraPreviewVC, context: Context) {
        uiVC.session = session
    }
}
