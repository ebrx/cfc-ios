import SwiftUI

struct ContentView: View {
    @EnvironmentObject var decoder: CimbarDecoder
    @StateObject private var camera = CameraManager()
    @State private var showingFiles = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            // Camera preview
            CameraPreview(session: camera.session)
                .ignoresSafeArea()

            // Guide brackets — color reflects scan state
            GuideBrackets(active: decoder.isDecoding)
                .stroke(
                    decoder.decodedCount > 0 ? Color.green.opacity(0.9) :
                    decoder.isDecoding       ? Color.yellow.opacity(0.9) :
                                               Color.white.opacity(0.6),
                    lineWidth: 3
                )
                .ignoresSafeArea()

            // Overlay UI
            VStack {
                // Top status bar
                HStack {
                    statusBadge
                    Spacer()
                    modeIndicator
                }
                .padding(.horizontal, 20)
                .padding(.top, 50)

                Spacer()

                // Bottom controls
                VStack(spacing: 12) {
                    if !decoder.decodedFiles.isEmpty {
                        receivedBanner
                    }

                    HStack(spacing: 40) {
                        Button(action: { showingFiles = true }) {
                            VStack(spacing: 4) {
                                Image(systemName: "folder.fill")
                                    .font(.title2)
                                Text("\(decoder.decodedCount) files")
                                    .font(.caption)
                            }
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        Button(action: {
                            if let url = URL(string: "https://cimbar.org") {
                                openURL(url)
                            }
                        }) {
                            VStack(spacing: 4) {
                                Image(systemName: "arrow.up.circle.fill")
                                    .font(.title2)
                                Text("Send")
                                    .font(.caption)
                            }
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .foregroundColor(.white)
                }
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            camera.requestPermissionAndStart()
            camera.onFrame = { [weak decoder] rgba, w, h in
                decoder?.processFrame(rgba: rgba, width: w, height: h)
            }
        }
        .onDisappear {
            camera.stop()
        }
        .sheet(isPresented: $showingFiles) {
            FilesListView(files: decoder.decodedFiles)
        }
        .alert("Camera Error", isPresented: .constant(camera.errorMessage != nil)) {
            Button("OK") { camera.errorMessage = nil }
        } message: {
            Text(camera.errorMessage ?? "")
        }
    }

    var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(decoder.isDecoding ? Color.yellow : Color.green)
                .frame(width: 8, height: 8)
            Text(decoder.isDecoding ? "Decoding..." : "Ready")
                .font(.caption)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    var modeIndicator: some View {
        HStack(spacing: 6) {
            Image(systemName: "camera.viewfinder")
                .font(.caption)
            Text(modeLabel)
                .font(.caption)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    var modeLabel: String {
        if decoder.detectedMode == 0 { return "Auto" }
        switch decoder.detectedMode {
        case 4:  return "4C"
        case 66: return "Bu"
        case 67: return "Bm"
        default: return "B"
        }
    }

    var receivedBanner: some View {
        Text("File received! \(decoder.decodedCount) total")
            .font(.subheadline)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.green.opacity(0.8))
            .clipShape(Capsule())
    }
}

struct GuideBrackets: Shape {
    var active: Bool = false

    func path(in rect: CGRect) -> Path {
        // Draw a centered square scan box (75% of the shorter screen dimension).
        // This matches Android UX and guides the user to fill the box with the barcode,
        // keeping the barcode large enough in the frame for anchor detection.
        let boxSide = min(rect.width, rect.height) * 0.75
        let cx = rect.midX
        let cy = rect.midY

        let left   = cx - boxSide / 2
        let right  = cx + boxSide / 2
        let top    = cy - boxSide / 2
        let bottom = cy + boxSide / 2

        let len   = boxSide * 0.15   // primary arm length
        let lenSm = boxSide * 0.08   // secondary (bottom-right) arm length
        let thick: CGFloat = 3

        var path = Path()

        // Top-left
        path.move(to: CGPoint(x: left, y: top + len))
        path.addLine(to: CGPoint(x: left, y: top))
        path.addLine(to: CGPoint(x: left + len, y: top))
        // Top-right
        path.move(to: CGPoint(x: right - len, y: top))
        path.addLine(to: CGPoint(x: right, y: top))
        path.addLine(to: CGPoint(x: right, y: top + len))
        // Bottom-left
        path.move(to: CGPoint(x: left, y: bottom - len))
        path.addLine(to: CGPoint(x: left, y: bottom))
        path.addLine(to: CGPoint(x: left + len, y: bottom))
        // Bottom-right: smaller bracket — cimbar's secondary anchor is half-size
        path.move(to: CGPoint(x: right - lenSm, y: bottom))
        path.addLine(to: CGPoint(x: right, y: bottom))
        path.addLine(to: CGPoint(x: right, y: bottom - lenSm))

        return path.strokedPath(StrokeStyle(lineWidth: thick, lineCap: .round, lineJoin: .round))
    }
}
