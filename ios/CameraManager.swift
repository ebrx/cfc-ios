import AVFoundation
import CoreVideo

final class CameraManager: NSObject, ObservableObject {
    @Published var isRunning = false
    @Published var errorMessage: String?

    let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let queue = DispatchQueue(label: "camera.frame.queue", qos: .userInitiated)

    var onFrame: ((Data, Int, Int) -> Void)?

    override init() {
        super.init()
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        output.alwaysDiscardsLateVideoFrames = true
    }

    func requestPermissionAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted {
                    DispatchQueue.main.async { self?.setupSession() }
                }
            }
        default:
            errorMessage = "Camera access denied. Please enable in Settings."
        }
    }

    private func setupSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(
            .builtInWideAngleCamera, for: .video, position: .back
        ) else {
            errorMessage = "No back camera available."
            session.commitConfiguration()
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            guard session.canAddInput(input) else {
                errorMessage = "Cannot add camera input."
                session.commitConfiguration()
                return
            }
            session.addInput(input)

            // Configure for high FPS
            try device.lockForConfiguration()
            device.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30)
            device.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30)
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            // Bias exposure downward. A bright screen surrounded by a darker room makes
            // auto-exposure overexpose the screen, lifting the cimbar code's black
            // background and anchor rings to gray -> no black/white contrast -> the
            // Scanner finds 0 anchors. Pulling exposure down keeps blacks black.
            let targetBias: Float = -1.5
            let bias = max(device.minExposureTargetBias, min(device.maxExposureTargetBias, targetBias))
            device.setExposureTargetBias(bias, completionHandler: nil)
            device.unlockForConfiguration()

            guard session.canAddOutput(output) else {
                errorMessage = "Cannot add camera output."
                session.commitConfiguration()
                return
            }
            session.addOutput(output)

            // Rotate pixel buffers to match device portrait orientation.
            // AVCaptureVideoPreviewLayer handles this automatically for the on-screen
            // preview, but the raw sample buffers arrive in sensor-native landscape
            // orientation unless we set this explicitly.
            if let connection = output.connection(with: .video),
               connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }

            output.setSampleBufferDelegate(self, queue: queue)

            session.commitConfiguration()

            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
                DispatchQueue.main.async { self?.isRunning = true }
            }
        } catch {
            errorMessage = "Camera setup error: \(error.localizedDescription)"
            session.commitConfiguration()
        }
    }

    func stop() {
        session.stopRunning()
        isRunning = false
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)

        guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else { return }

        // Copy BGRA pixel rows into a contiguous buffer (handles row stride padding).
        // The C++ bridge converts BGRA→RGB via OpenCV, so no channel swap needed here.
        var bgraData = Data(count: width * height * 4)
        bgraData.withUnsafeMutableBytes { dst in
            let src = baseAddress.assumingMemoryBound(to: UInt8.self)
            let dstPtr = dst.baseAddress!.assumingMemoryBound(to: UInt8.self)
            for row in 0..<height {
                memcpy(dstPtr + row * width * 4, src + row * bytesPerRow, width * 4)
            }
        }

        onFrame?(bgraData, width, height)
    }
}
