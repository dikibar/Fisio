import SwiftUI

struct ContentView: View {
    @State private var session = MotionSession()
    @State private var exercise = RecordingName.Exercise.forwardElevation
    @State private var kind = RecordingName.Kind.ref1
    @AppStorage("person") private var person = 1
    @AppStorage("day") private var day = 1
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(status)
                    if let problem = session.backgroundProblem {
                        Label(problem, systemImage: "exclamationmark.triangle")
                    }
                    Text("P\(name.person) · Hari \(name.day) · \(name.exercise.title) · \(name.kind.title)").font(.footnote)
                    if session.isActive {
                        Button("Berhenti", role: .destructive, action: session.stop)
                    } else {
                        Button("Mulai", action: start)
                    }
                }
                if !session.isActive {
                    Section("Set") {
                        Picker("Peserta", selection: $person) {
                            ForEach(1...20, id: \.self) { Text("P\($0)") }
                        }
                        Picker("Hari", selection: $day) {
                            ForEach(1...2, id: \.self) { Text("\($0)") }
                        }
                        Picker("Latihan", selection: $exercise) {
                            ForEach(RecordingName.Exercise.allCases, id: \.self) { Text($0.title) }
                        }
                        Picker("Jenis", selection: $kind) {
                            ForEach(RecordingName.Kind.allCases, id: \.self) { Text($0.title) }
                        }
                        NavigationLink("Daftar rekaman") { RecordingsView() }
                    }
                }
                if session.stats.count > 0 {
                    StatsSection(stats: session.stats)
                }
            }
            .navigationTitle("Rekam")
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            session.isDimmed = phase != .active
        }
    }

    private var name: RecordingName {
        RecordingName(person: person, day: day, exercise: exercise, kind: kind)
    }

    private func start() {
        session.start(savingTo: .documentsDirectory.appending(path: name.fileName))
    }

    private var status: String {
        switch session.state {
        case .idle: "Siap merekam"
        case .waiting: "Menunggu data sensor"
        case .running: "Merekam"
        case .finished: session.stats.count > 0 ? "Tersimpan" : "Tidak ada data yang terekam"
        case .failed(let message): message
        }
    }
}

struct RecordingsView: View {
    @State private var files: [URL] = []
    @State private var toDelete: URL?
    @State private var problem: String?

    var body: some View {
        List {
            if let problem { Text(problem) }
            if files.isEmpty { Text("Belum ada rekaman") }
            ForEach(files, id: \.self) { file in
                Button(file.deletingPathExtension().lastPathComponent) { toDelete = file }
                    .font(.footnote)
                    .accessibilityHint("Hapus rekaman ini")
            }
        }
        .navigationTitle("Rekaman")
        .onAppear(perform: load)
        .confirmationDialog("Hapus rekaman ini?", isPresented: .init(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }),
                            presenting: toDelete) { file in
            Button("Hapus", role: .destructive) { delete(file) }
        } message: { file in
            Text("\(file.lastPathComponent) tidak bisa dikembalikan.")
        }
    }

    private func load() {
        do {
            files = try FileManager.default.contentsOfDirectory(at: .documentsDirectory, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "csv" }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
        } catch {
            problem = error.localizedDescription
        }
    }

    private func delete(_ file: URL) {
        do {
            try FileManager.default.removeItem(at: file)
            problem = nil
        } catch {
            problem = error.localizedDescription
        }
        load()
    }
}

extension RecordingName.Exercise {
    var title: String {
        switch self {
        case .forwardElevation: "Angkat depan"
        case .externalRotation: "Rotasi luar"
        case .trapeziusRow: "Tarikan trapezius"
        }
    }
}

extension RecordingName.Kind {
    var title: String {
        switch self {
        case .ref1: "Acuan 1"
        case .ref2: "Acuan 2"
        case .ref3: "Acuan 3"
        case .good: "Benar"
        case .short: "Pendek"
        case .fast: "Cepat"
        case .form: "Bentuk berubah"
        }
    }
}

struct StatsSection: View {
    let stats: MotionStats

    var body: some View {
        Section("Hasil") {
            row("Sampel", stats.count.formatted())
            row("Durasi", seconds(stats.duration, 0))
            row("Laju median", stats.medianRate.map { "\($0.formatted(.number.precision(.fractionLength(1)))) Hz" })
            row("Selang p95", stats.p95Interval.map { seconds($0, 3) })
            row("Jeda terpanjang", stats.longestGap.map { seconds($0, 3) })
            row("Saat layar redup", stats.dimmedCount.formatted())
            row("Ditolak", stats.rejected.formatted())
            row("Percepatan", "\(stats.meanAcceleration.formatted(.number.precision(.fractionLength(2)))) g")
        }
    }

    private func seconds(_ value: TimeInterval, _ digits: Int) -> String {
        "\(value.formatted(.number.precision(.fractionLength(digits)))) dtk"
    }

    private func row(_ title: String, _ value: String?) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(.footnote).foregroundStyle(.secondary)
            Text(value ?? "–").monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Awal") {
    ContentView()
}

#Preview("Hasil") {
    var stats = MotionStats()
    for i in 0..<3000 {
        stats.add(timestamp: Double(i) * 0.02, acceleration: 1, dimmed: i > 1500)
    }
    return List { StatsSection(stats: stats) }
}
