import SwiftUI

/// Moves the user on to the Watch, or explains what is missing.
struct ConnectScreen: View {
    let diary: TrainingDiary
    let checkAgain: () -> Void
    let onDone: () -> Void

    var body: some View {
        switch diary.presence {
        case .notPaired:
            ConnectPage(title: "Apple Watch belum dipasangkan") {
                WatchFrame(isActive: false) { Image(systemName: "applewatch").font(.system(size: 60, weight: .medium)).foregroundStyle(.action) }
            } rows: {
                StepsCard(("Buka aplikasi Watch", "Ada di iPhone ini"), ("Pasangkan jammu", "Ikuti petunjuk di layar"),
                          ("Kembali ke sini", "Rencanamu tetap tersimpan"))
            } actions: {
                Button("Cek lagi", action: checkAgain).buttonStyle(.pill(.dark))
                Button("Nanti saja", action: onDone).buttonStyle(.pill(.quiet))
            }
        case .appMissing:
            ConnectPage(title: "Pasang aplikasi di Apple Watch") {
                WatchFrame { AppOnWatch() }
            } rows: {
                StepsCard(("Buka aplikasi Watch", "Ada di iPhone ini"), ("Cari Latihan Bahu", "Di daftar aplikasi yang tersedia"),
                          ("Pasang, lalu tunggu", "Aplikasi muncul di jam"))
            } actions: {
                Button("Cek lagi", action: checkAgain).buttonStyle(.pill(.dark))
                Button("Nanti saja", action: onDone).buttonStyle(.pill(.quiet))
            }
        case .ready, .unknown:
            ConnectPage(title: "Lanjutkan di Apple Watch") {
                WatchFrame { FirstExercise(plan: diary.plan) }
            } rows: {
                ConnectProgress(diary: diary)
            } actions: {
                Button(isReady ? "Selesai" : "Nanti saja", action: onDone).buttonStyle(.pill(isReady ? .dark : .quiet))
            }
        }
    }

    private var isReady: Bool { diary.isPlanOnWatch && diary.watch.sensor == .working }
}

private struct ConnectPage<Picture: View, Rows: View, Actions: View>: View {
    let title: String
    @ViewBuilder let picture: Picture
    @ViewBuilder let rows: Rows
    @ViewBuilder let actions: Actions

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                picture
                TitleBlock(title: title)
                rows
            }
            .padding(.horizontal, 24)
        }
        .background { ZStack { Color.backdrop; Glow(center: UnitPoint(x: 0.5, y: 0.2)) }.ignoresSafeArea() }
        .bottomActions { actions }
        .barTitle("")
    }
}

private struct AppOnWatch: View {
    var body: some View {
        VStack(spacing: 6) {
            Ribbon(heights: [1, 1, 1, 1], showsBase: false).frame(width: 40, height: 26)
                .frame(width: 76, height: 76).background(.notice, in: .circle)
            Text("Latihan Bahu").font(.app(15, .semibold)).foregroundStyle(.ink)
            Text("Belum terpasang").font(.app(12)).foregroundStyle(.inkSoft)
        }
    }
}

private struct FirstExercise: View {
    let plan: Plan?

    var body: some View {
        if let item = plan?.items.first, let movement = item.movements.first {
            WatchMock(movement: movement, title: item.exercise.title, detail: "\(movement.side.title), \(item[movement.side] ?? 0) repetisi",
                      buttons: [("Mulai", .main)])
        }
    }
}

private struct ConnectProgress: View {
    let diary: TrainingDiary

    var body: some View {
        let count = diary.plan?.items.count ?? 0, references = diary.references.count
        VStack(spacing: 26) {
            IconRow(symbol: "applewatch", title: diary.isPlanOnWatch ? "Rencana terkirim" : "Mengirim rencana",
                    detail: diary.isPlanOnWatch ? "\(count) latihan" : "Buka aplikasi di jam, lalu dekatkan",
                    trailing: diary.isPlanOnWatch ? .done : .none, isFilled: true)
            IconRow(symbol: "waveform.path.ecg", title: "Sensor gerak", detail: diary.watch.sensor.text,
                    trailing: diary.watch.sensor == .working ? .done : .none, isFilled: diary.watch.sensor == .working)
            NavigationLink(value: Route.countFirst) {
                IconRow(symbol: "person", title: "Acuan", detail: references > 0 ? "\(references) acuan tersimpan" : "Direkam bersama fisioterapis",
                        trailing: references > 0 ? .done : .chevron, isFilled: references > 0)
            }
        }
        .padding(18)
        .card()
    }
}

extension SensorStatus {
    var text: String {
        switch self {
        case .unknown: "Menunggu izin di jam"
        case .working: "Aktif"
        case .denied: "Belum diizinkan"
        case .missing: "Tidak ada di jam ini"
        }
    }
}

/// Explains that the Watch also counts without a reference.
struct CountFirstScreen: View {
    @Environment(\.dismiss) private var dismiss
    private let heights = [1, 0.97, 1, 0.98, 1, 0.95, 1, 0.98, 0.97, 1, 0.98, 0.99]

    var body: some View {
        PicturePage(height: 360, edge: .sheet) {
            PlacedPicture(picture: .exercise(.forwardElevation), rect: CGRect(x: 60, y: 10, width: 460, height: 502))
        } content: {
            VStack(alignment: .leading, spacing: 28) {
                TitleBlock(title: "Mulai tanpa acuan", detail: "Jam tetap menghitung repetisi. Rekam acuan nanti, saat bertemu fisioterapis.")
                Example(title: "Sekarang", result: "12 repetisi", heights: heights)
                Example(title: "Dengan acuan", result: Method.judgesSingleReps ? "9 dari 12 mirip" : "12 repetisi, mirip acuan",
                        heights: Method.judgesSingleReps ? heights.prefix(9) + [0.7, 0.62, 0.52] : heights)
            }
        }
        .bottomActions(on: .white) { Button("Mengerti") { dismiss() }.buttonStyle(.pill(.dark)) }
        .barTitle("")
    }

    private struct Example: View {
        let title: String
        let result: String
        let heights: [Double]

        var body: some View {
            VStack(spacing: 14) {
                HStack {
                    Text(title).font(.app(17, .semibold)).foregroundStyle(.ink)
                    Spacer()
                    Text(result).foregroundStyle(.inkSoft)
                }
                Ribbon(heights: heights, staggered: true, showsBase: false).frame(height: 60)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
