import SwiftUI

struct RecordingsView: View {
    let store: RecordingStore
    let phone: PhoneLink
    @State private var files: [URL] = []
    @State private var toDelete: URL?
    @State private var problem: String?

    var body: some View {
        List {
            if let problem { Text(problem) }
            if let problem = phone.problem { Text("Pengiriman gagal: \(problem)") }
            if files.isEmpty { Text("Belum ada rekaman") }
            ForEach(files, id: \.self) { file in
                Button { toDelete = file } label: {
                    VStack(alignment: .leading) {
                        Text(file.deletingPathExtension().lastPathComponent).font(.footnote)
                        Text(phone.isDelivered(file) ? "Sudah di iPhone" : "Belum terkirim")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
                .accessibilityHint("Hapus rekaman ini")
            }
        }
        .navigationTitle("Rekaman")
        .onAppear(perform: load)
        .confirmationDialog("Hapus rekaman ini?", isPresented: .init(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }),
                            presenting: toDelete) { file in
            Button("Hapus", role: .destructive) { delete(file) }
        } message: { file in
            Text(phone.isDelivered(file)
                ? "\(file.lastPathComponent) sudah terkirim ke iPhone dan akan dihapus dari jam."
                : "\(file.lastPathComponent) belum ada di iPhone dan tidak bisa dikembalikan.")
        }
    }

    private func load() {
        do {
            files = try store.files()
        } catch {
            problem = error.localizedDescription
        }
    }

    private func delete(_ file: URL) {
        do {
            try store.delete(file)
            problem = nil
        } catch {
            problem = error.localizedDescription
        }
        load()
    }
}
