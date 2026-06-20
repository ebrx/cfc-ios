import SwiftUI

struct FilesListView: View {
    let files: [CimbarDecoder.DecodedFile]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if files.isEmpty {
                    ContentUnavailableView(
                        "No Files Yet",
                        systemImage: "tray",
                        description: Text("Point your camera at a cimbar code stream to receive files.")
                    )
                } else {
                    ForEach(files.reversed()) { file in
                        FileRow(file: file)
                    }
                }
            }
            .navigationTitle("Received Files")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct FileRow: View {
    let file: CimbarDecoder.DecodedFile
    @State private var showingShareSheet = false

    var body: some View {
        HStack {
            Image(systemName: fileIcon)
                .foregroundColor(.accentColor)
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                Text(file.filename)
                    .font(.body)
                Text(fileSize)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button {
                showingShareSheet = true
            } label: {
                Image(systemName: "square.and.arrow.up")
            }
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $showingShareSheet) {
            ActivityViewController(activityItems: [file.url])
        }
    }

    var fileIcon: String {
        let ext = (file.filename as NSString).pathExtension.lowercased()
        switch ext {
        case "pdf":  return "doc.richtext"
        case "png", "jpg", "jpeg", "gif": return "photo"
        case "mp4", "mov": return "video"
        case "zip", "gz", "tar": return "archivebox"
        case "txt", "md": return "doc.text"
        default: return "doc"
        }
    }

    var fileSize: String {
        let path = file.url.path
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: path),
              let size = attrs[.size] as? Int64 else { return "" }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

struct ActivityViewController: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
