import SwiftUI

struct RecordView: View {
    let session: RecordingSession
    let store: RecordingStore
    let phone: PhoneLink
    @State private var exercise = Exercise.forwardElevation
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
                        Button("Mulai", action: { session.start(name) })
                        Text("Setelah Mulai, diam 3 detik dulu.").font(.footnote)     // ml/own.py leaves these seconds out, like the app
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
                            ForEach(Exercise.allCases, id: \.self) { Text($0.title) }
                        }
                        Picker("Jenis", selection: $kind) {
                            ForEach(RecordingName.Kind.allCases, id: \.self) { Text($0.title) }
                        }
                        NavigationLink("Daftar rekaman") { RecordingsView(store: store, phone: phone) }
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
            if phase == .active { phone.sendPending() }
        }
    }

    private var name: RecordingName {
        RecordingName(person: person, day: day, exercise: exercise, kind: kind)
    }

    private var status: String {
        switch session.state {
        case .idle: "Siap merekam"
        case .waiting: "Menunggu data sensor"
        case .running: "Merekam"
        case .finished: session.stats.count > 0 ? "Tersimpan" : "Tidak ada data yang terekam"
        case .failed(let failure): failure.message + (session.stats.count > 0 ? " Data sebelumnya tersimpan." : "")
        }
    }
}
