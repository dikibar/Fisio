import SwiftUI

struct WaitingForPlanScreen: View {
    let checkAgain: () -> Void

    var body: some View {
        WatchScreen {
            VStack(alignment: .leading, spacing: 8) {
                IconCircle(symbol: "applewatch", background: .glow)
                Message(title: "Belum ada rencana", detail: "Buka aplikasi di iPhone, lalu dekatkan ke jam.")
            }
        } actions: {
            Button("Cek lagi", action: checkAgain).buttonStyle(.pill(.dark))
        }
    }
}

struct WearWatchScreen: View {
    let side: Side
    let next: () -> Void

    var body: some View {
        WatchScreen(glows: true) {
            VStack(spacing: 6) {
                WristPicture(side: side)
                Message(title: "Di lengan \(side.lower)", detail: "Tali pas, tidak longgar")
            }
        } actions: {
            Button("Sudah dipasang", action: next).buttonStyle(.pill(.dark))
        }
    }
}

/// The forearm with a Watch on the wrist.
private struct WristPicture: View {
    let side: Side

    var body: some View {
        GeometryReader { space in
            let w = space.size.width
            ZStack {
                // The picture shows the whole body with the arm to the right; only the forearm is wanted.
                Image(.armLevel).resizable().scaledToFit()
                    .frame(width: w * 3, height: w * 2.2)
                    .position(x: -w * 0.3, y: space.size.height * 0.75)
                Image(systemName: "applewatch")
                    .font(.system(size: 52, weight: .bold))
                    .foregroundStyle(.ink)
                    .background { RoundedRectangle(cornerRadius: 8).fill(.action).frame(width: 26, height: 30) }
                    .position(x: w * 0.86, y: space.size.height * 0.5)
            }
            .scaleEffect(x: side == .right ? 1 : -1)
        }
        .frame(height: CGFloat(78).scaled)
        .padding(.horizontal, -10)
        .accessibilityHidden(true)
    }
}

struct SensorIntroScreen: View {
    let next: () -> Void

    var body: some View {
        WatchScreen {
            VStack(alignment: .leading, spacing: 8) {
                IconCircle(symbol: "waveform.path.ecg", background: .glow)
                Message(title: "Sensor gerak", detail: "Untuk menghitung repetisi. Tidak dikirim ke server.")
            }
        } actions: {
            Button("Lanjut", action: next).buttonStyle(.pill(.dark))
        }
    }
}

struct SensorDeniedScreen: View {
    let close: () -> Void
    let retry: () -> Void

    var body: some View {
        WatchScreen {
            Message(title: "Sensor belum aktif", detail: "Di iPhone, buka Pengaturan, Privasi & Keamanan, Gerakan & Kebugaran.")
        } actions: {
            Button("Nanti", action: close).buttonStyle(.pill(.quiet))
            Button("Cek lagi", action: retry).buttonStyle(.pill(.dark))
        }
    }
}

struct SensorMissingScreen: View {
    let close: () -> Void

    var body: some View {
        WatchScreen {
            VStack(alignment: .leading, spacing: 8) {
                IconCircle(symbol: "waveform.path.ecg", background: .quiet)
                Message(title: "Sensor tidak ada", detail: "Jam ini tidak bisa membaca gerakan, jadi repetisi tidak terhitung.")
            }
        } actions: {
            Button("Tutup", action: close).buttonStyle(.pill(.dark))
        }
    }
}

struct ReadyScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen {
            VStack(spacing: CGFloat(14).scaled) {
                DoneMark()
                Message(title: "Jam siap dipakai", detail: "Rekam acuan dulu?", alignment: .center)
            }
        } actions: {
            Button("Latihan") { flow.show(.today) }.buttonStyle(.pill(.quiet))
            Button("Rekam", action: flow.recordFirstReference).buttonStyle(.pill())
        }
    }
}

private struct IconCircle: View {
    let symbol: String
    let background: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(.ink)
            .frame(width: CGFloat(44).scaled, height: CGFloat(44).scaled)
            .background(background, in: .circle)
            .accessibilityHidden(true)
    }
}
