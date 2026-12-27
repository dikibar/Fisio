import SwiftUI

struct DataScreen: View {
    let diary: TrainingDiary
    let onWiped: (_ sets: Int, _ references: Int) -> Void
    @State private var asksToWipe = false

    var body: some View {
        let sets = diary.sets, references = diary.references.count
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                AdaptiveRow {
                    NumberCard(value: sets.count, text: sets.first.map { "set sejak \($0.start.dayMonth)" } ?? "set tersimpan")
                    NumberCard(value: references, text: "acuan tersimpan")
                }
                .fixedSize(horizontal: false, vertical: true)
                SyncRow(diary: diary).padding(18).card()
                Text("Semua data hanya ada di Apple Watch dan iPhone kamu.").foregroundStyle(.ink).padding(.vertical, 10)
                VStack(spacing: 26) {
                    NavigationLink(value: Route.sensor) {
                        IconRow(symbol: "waveform.path.ecg", title: "Izin sensor gerak", detail: diary.watch.sensor.text,
                                trailing: diary.watch.sensor == .working ? .none : .chevron)
                    }
                    .disabled(diary.watch.sensor == .working)
                    NavigationLink(value: Route.about) {
                        IconRow(symbol: "info", title: "Tentang aplikasi", detail: "Batasnya dan sumber gambar", trailing: .chevron)
                    }
                }
                .padding(18).card()
            }
            .padding(.horizontal, 24).padding(.top, 8)
        }
        .background(.backdrop)
        .bottomActions {
            Button { asksToWipe = true } label: {
                Text("Hapus semua data").font(.app(18, .semibold)).foregroundStyle(.danger)
                    .frame(maxWidth: .infinity, minHeight: 58).background(.notice, in: .capsule)
            }
        }
        .barTitle("Data latihan")
        .sheet(isPresented: $asksToWipe) {
            SheetCard(title: "Hapus \(sets.count) set dan \(references) acuan?",
                      detail: "Data di iPhone dan Apple Watch akan hilang dan tidak bisa dikembalikan. Acuan perlu direkam lagi bersama fisioterapis.") {} actions: {
                Button("Hapus semua") {
                    asksToWipe = false
                    diary.wipe()
                    onWiped(sets.count, references)
                }
                .buttonStyle(.pill(.danger))
                Button("Batal") { asksToWipe = false }.buttonStyle(.pill(.quiet))
            }
        }
    }
}

private struct NumberCard: View {
    let value: Int
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            NumberText(value: value, size: 72)
            Text(text).font(.app(17, .semibold)).foregroundStyle(.inkSoft).fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card()
        .accessibilityElement(children: .combine)
    }
}

private struct SyncRow: View {
    let diary: TrainingDiary

    var body: some View {
        if diary.isWipePending {
            IconRow(symbol: "applewatch", title: "Tinggal data lama di jam", detail: "Terhapus sendiri saat jam dekat")
        } else if let date = diary.lastSync {
            IconRow(symbol: "applewatch", title: "Terakhir sinkron \(date.clock)",
                    detail: "\(Calendar.current.isDateInToday(date) ? "Hari ini" : date.dayTitle), dari Apple Watch")
        } else {
            IconRow(symbol: "applewatch", title: "Belum pernah sinkron", detail: "Buka aplikasi di Apple Watch")
        }
    }
}

/// After an erase: waits for the Watch, then confirms.
struct WipedScreen: View {
    let diary: TrainingDiary
    let sets: Int
    let references: Int
    let onDone: () -> Void

    var body: some View {
        if diary.isWipePending {
            WaitingForWatch(onClose: onDone)
        } else {
            PicturePage(height: 430, edge: .fade) {
                ZStack {
                    Color.backdrop
                    PlacedPicture(picture: .plainTorso, rect: CGRect(x: -103, y: 64, width: 600, height: 450))
                }
            } content: {
                VStack(alignment: .leading, spacing: 18) {
                    Image(systemName: "checkmark").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 64, height: 64).background(.action, in: .circle).accessibilityHidden(true)
                    TitleBlock(title: "Semua data sudah dihapus", detail: "\(sets) set dan \(references) acuan sudah hilang dari iPhone dan Apple Watch.")
                }
            }
            .bottomActions { Button(action: onDone) { ArrowLabel(title: "Mulai dari awal") }.buttonStyle(.pill(.dark)) }
        }
    }
}

private struct WaitingForWatch: View {
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                WatchFrame { Image(systemName: "applewatch").font(.system(size: 60, weight: .medium)).foregroundStyle(.inkSoft) }.padding(.top, 60)
                TitleBlock(title: "Tinggal data di jam", detail: "Dekatkan Apple Watch ke iPhone. Data di jam akan terhapus sendiri.")
                VStack(spacing: 26) {
                    IconRow(symbol: "checkmark", title: "iPhone ini", detail: "Sudah dihapus", trailing: .done, isFilled: true)
                    IconRow(symbol: "applewatch", title: "Apple Watch", detail: "Menunggu terhubung")
                }
                .padding(18).card()
            }
            .padding(.horizontal, 24)
        }
        .background { ZStack { Color.backdrop; Glow(center: UnitPoint(x: 0.5, y: 0.2)) }.ignoresSafeArea() }
        .bottomActions { Button("Tutup", action: onClose).buttonStyle(.pill(.quiet)) }
    }
}

struct SensorScreen: View {
    let status: SensorStatus
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                WatchFrame { Image(systemName: "waveform.path.ecg").font(.system(size: 56, weight: .semibold)).foregroundStyle(.action).accessibilityHidden(true) }.padding(.top, 8)
                switch status {
                case .working:
                    TitleBlock(title: "Sensor gerak aktif", detail: "Jam bisa menghitung repetisi.")
                case .missing:
                    TitleBlock(title: "Sensor tidak ada", detail: "Apple Watch ini tidak bisa membaca gerakan, jadi repetisi tidak terhitung.")
                case .unknown:
                    TitleBlock(title: "Sensor belum pernah dipakai", detail: "Statusnya terlihat setelah set pertama di jam.")
                case .denied:
                    TitleBlock(title: "Sensor gerak belum aktif")
                    StepsCard(("Buka Pengaturan", "Di iPhone ini"), ("Pilih Privasi & Keamanan", "Lalu Gerakan & Kebugaran"),
                              ("Nyalakan Latihan Bahu", "Jam bisa menghitung lagi"))
                }
            }
            .padding(.horizontal, 24)
        }
        .background { ZStack { Color.backdrop; Glow(center: UnitPoint(x: 0.5, y: 0.2)) }.ignoresSafeArea() }
        .bottomActions {
            if status == .denied {
                Button("Buka Pengaturan") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }.buttonStyle(.pill(.dark))
            }
        }
        .barTitle("Izin sensor")
    }
}

struct AboutScreen: View {
    private static let facts = [
        ("Yang dilakukan", "Menghitung repetisi dan membandingkannya dengan acuanmu sendiri."),
        ("Yang tidak dilakukan", "Mendiagnosis, mengobati, atau menggantikan fisioterapis."),
        ("Data", "Tersimpan di iPhone dan Apple Watch. Tidak ada akun, dan tidak dikirim ke server."),
        ("Gambar anatomi", "BodyParts3D, © The Database Center for Life Science, CC Attribution 4.0 International."),
        ("Huruf", "Urbanist, SIL Open Font License 1.1."),
    ]

    var body: some View {
        PicturePage(height: 280, edge: .sheet) {
            PlacedPicture(picture: .exercise(.forwardElevation), rect: CGRect(x: 80, y: -30, width: 440, height: 480))
        } content: {
            VStack(alignment: .leading, spacing: 22) {
                TitleBlock(title: "Tentang aplikasi")
                ForEach(Self.facts, id: \.0) { title, text in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.app(17, .semibold)).foregroundStyle(.ink)
                        Text(text).foregroundStyle(.inkSoft).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("Versi \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                    .font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
            }
        }
        .barTitle("")
    }
}
