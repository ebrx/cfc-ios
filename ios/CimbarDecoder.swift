import Foundation

final class CimbarDecoder: ObservableObject {
    @Published var decodedFiles: [DecodedFile] = []
    @Published var isDecoding = false
    @Published var detectedMode: Int = 0
    @Published var decodedCount: Int = 0

    private var handle: UnsafeMutableRawPointer?
    private let frameInterval = 2  // Process every Nth frame
    private var frameCounter = 0
    private var modeLocked = false

    struct DecodedFile: Identifiable {
        let id = UUID()
        let filename: String
        let url: URL
    }

    init() {
        let docsPath = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first!
        let cfcPath = docsPath + "/cfc_decoded"
        try? FileManager.default.createDirectory(atPath: cfcPath, withIntermediateDirectories: true)

        handle = cfcPath.withCString { path in
            cimbar_decoder_create(path, 0)  // mode 0 = auto-detect
        }
    }

    deinit {
        if let h = handle {
            cimbar_decoder_destroy(h)
        }
    }

    func processFrame(rgba: Data, width: Int, height: Int) {
        guard let h = handle else { return }

        frameCounter += 1
        if frameCounter % frameInterval != 0 { return }

        DispatchQueue.main.async { self.isDecoding = true }

        var filename: UnsafePointer<CChar>?
        let bytes = rgba.withUnsafeBytes { ptr -> Int32 in
            guard let base = ptr.baseAddress?.assumingMemoryBound(to: UInt8.self) else {
                return 0
            }
            return cimbar_decoder_add_frame(h, base, Int32(width), Int32(height), &filename)
        }

        if bytes > 0, let fname = filename {
            let name = String(cString: fname)
            if !decodedFiles.contains(where: { $0.filename == name }) {
                let docsPath = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first!
                let fullPath = docsPath + "/cfc_decoded/" + name
                let file = DecodedFile(filename: name, url: URL(fileURLWithPath: fullPath))
                DispatchQueue.main.async {
                    self.decodedFiles.append(file)
                    self.decodedCount = self.decodedFiles.count
                }
            }
        }

        let mode = cimbar_decoder_detected_mode(h)
        let done = cimbar_decoder_num_done(h)

        if !modeLocked, mode > 0 {
            modeLocked = cimbar_decoder_set_mode(h, mode)
        }

        DispatchQueue.main.async {
            self.detectedMode = Int(mode)
            self.decodedCount = Int(done)
            self.isDecoding = false
        }
    }
}
