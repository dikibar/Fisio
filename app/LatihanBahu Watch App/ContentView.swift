import SwiftUI

struct ContentView: View {
    @State private var session = MotionSession()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(status)
                    if session.isActive {
                        Button("Berhenti", role: .destructive, action: session.stop)
                    } else {
                        Button("Mulai", action: session.start)
                    }
                    if let problem = session.backgroundProblem {
                        Label(problem, systemImage: "exclamationmark.triangle")
                    }
                }
                if session.stats.count > 0 {
                    StatsSection(stats: session.stats)
                }
            }
            .navigationTitle("Uji sensor")
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            session.isDimmed = phase != .active
        }
    }

    private var status: String {
        switch session.state {
        case .idle: "Siap mengukur"
        case .waiting: "Menunggu data sensor"
        case .running: "Mengukur"
        case .finished: "Selesai"
        case .failed(let message): message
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
