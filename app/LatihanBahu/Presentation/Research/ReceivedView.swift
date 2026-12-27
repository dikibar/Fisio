import SwiftUI

struct ReceivedView: View {
    let watch: WatchLink
    @State private var toDelete: [ReceivedStore.Recording] = []

    var body: some View {
        NavigationStack {
            List {
                if let problem = watch.problem {
                    Label(problem, systemImage: "exclamationmark.triangle")
                }
                ForEach(watch.recordings) { recording in
                    VStack(alignment: .leading) {
                        Text(recording.url.deletingPathExtension().lastPathComponent)
                        Text("\(recording.samples) sampel").foregroundStyle(.secondary)
                    }
                }
                .onDelete { toDelete = $0.map { watch.recordings[$0] } }
            }
            .overlay {
                if watch.recordings.isEmpty {
                    ContentUnavailableView("Belum ada rekaman", systemImage: "applewatch",
                                           description: Text("Rekam satu set di Apple Watch. Berkasnya akan muncul di sini."))
                }
            }
            .navigationTitle("Rekaman")
            .confirmationDialog("Hapus rekaman ini?", isPresented: .init(get: { !toDelete.isEmpty }, set: { if !$0 { toDelete = [] } }),
                                titleVisibility: .visible, presenting: toDelete) { recordings in
                Button("Hapus", role: .destructive) { recordings.forEach(watch.delete) }
            } message: { _ in
                Text("Pastikan berkasnya sudah ada di Mac. Rekaman tidak bisa dikembalikan.")
            }
            .toolbar {
                if !watch.recordings.isEmpty {
                    ShareLink("Bagikan semua", items: watch.recordings.map(\.url))
                }
            }
        }
    }
}
