import SwiftUI

struct ReceivedView: View {
    let watch: WatchLink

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
                .onDelete { $0.map { watch.recordings[$0] }.forEach(watch.delete) }
            }
            .overlay {
                if watch.recordings.isEmpty {
                    ContentUnavailableView("Belum ada rekaman", systemImage: "applewatch",
                                           description: Text("Rekam satu set di Apple Watch. Berkasnya akan muncul di sini."))
                }
            }
            .navigationTitle("Rekaman")
            .toolbar {
                if !watch.recordings.isEmpty {
                    ShareLink("Bagikan semua", items: watch.recordings.map(\.url))
                }
            }
        }
    }
}
