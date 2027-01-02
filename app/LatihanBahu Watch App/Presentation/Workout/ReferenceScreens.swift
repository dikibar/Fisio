import SwiftUI

struct InviteScreen: View {
    let flow: WorkoutFlow
    let movement: Movement
    @State private var showsGuide = false

    var body: some View {
        WatchScreen(howTo: { showsGuide = true }, movement: movement) {
            Message(title: "Rekam acuan", detail: flow.mustMoveWatch(to: movement.side)
                ? "\(movement.title). Pindahkan jam dulu."
                : "\(movement.title), minimal \(Method.referenceReps)")
        } actions: {
            Button("Nanti") { flow.skipReference(movement) }.buttonStyle(.pill(.quiet))
            Button("Rekam") { flow.start(.reference(movement)) }.buttonStyle(.pill())
        }
        .guideSheet(movement, isPresented: $showsGuide)
    }
}

struct OtherArmScreen: View {
    let flow: WorkoutFlow
    let movement: Movement
    @State private var showsGuide = false

    var body: some View {
        WatchScreen(howTo: { showsGuide = true }, movement: movement) {
            Message(title: "Lanjut lengan \(movement.side.lower)", detail: "Pindahkan jam dulu")
        } actions: {
            Button("Nanti") { flow.skipReference(movement) }.buttonStyle(.pill(.quiet))
            Button("Rekam") { flow.start(.reference(movement)) }.buttonStyle(.pill())
        }
        .guideSheet(movement, isPresented: $showsGuide)
    }
}

struct RecordingScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: "Merekam") {
            Button(action: flow.askToEnd) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        BigNumber(value: flow.live.count, size: 64)
                        if flow.hasEnoughForReference {
                            Image(systemName: "checkmark").font(.system(size: 17, weight: .bold)).foregroundStyle(.action).accessibilityHidden(true)
                            Text("cukup").font(.app(15)).foregroundStyle(.inkSoft)
                        }
                    }
                    if !flow.hasEnoughForReference {
                        Text(flow.live.count < Method.referenceReps ? "minimal \(Method.referenceReps)" : "sedikit lagi")
                            .font(.app(15)).foregroundStyle(.inkSoft)
                    }
                    Ribbon(heights: flow.liveHeights, total: Method.referenceReps).frame(height: CGFloat(48).scaled)
                    if !flow.hasEnoughForReference {
                        Text("Ketuk untuk berhenti").font(.app(13, relativeTo: .caption)).foregroundStyle(.inkSoft)
                            .frame(maxWidth: .infinity).padding(.top, 6)
                    }
                }
                .foregroundStyle(.ink)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Ketuk untuk menghentikan rekaman")
            .accessibilityAddTraits([.isButton, .updatesFrequently])
        } actions: {
            if flow.hasEnoughForReference {
                Button("Selesai", action: flow.finishRecording).buttonStyle(.pill(.dark))
            }
        }
    }
}

struct ReviewScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: "Acuan") {
            VStack(spacing: CGFloat(14).scaled) {
                Ribbon(heights: flow.liveHeights, staggered: true).frame(height: CGFloat(52).scaled)
                Message(title: "\(flow.recordedReps) repetisi", detail: flow.book.problem.map { "Belum tersimpan. \($0)" } ?? "Sudah sesuai?")
            }
        } actions: {
            Button("Ulang") { flow.show(.confirmDiscard) }.buttonStyle(.pill(.quiet))
            Button("Simpan", action: flow.saveRecording).buttonStyle(.pill(.dark))
        }
    }
}

struct ConfirmDiscardScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: "Acuan") {
            VStack(spacing: CGFloat(14).scaled) {
                Ribbon(heights: flow.liveHeights).frame(height: CGFloat(52).scaled).opacity(0.5)
                Message(title: "Buang rekaman?", detail: "\(flow.recordedReps) repetisi akan hilang")
            }
        } actions: {
            Button("Batal") { flow.show(.review) }.buttonStyle(.pill(.quiet))
            Button("Buang", action: flow.startAgain).buttonStyle(.pill(.danger))
        }
    }
}

struct ConfirmStopRecordingScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: "Merekam") {
            VStack(spacing: CGFloat(14).scaled) {
                Ribbon(heights: flow.liveHeights, total: Method.referenceReps).frame(height: CGFloat(52).scaled)
                Message(title: "Hentikan rekaman?", detail: "\(flow.live.count) repetisi tidak disimpan")
            }
        } actions: {
            Button("Hentikan", action: flow.stopRecording).buttonStyle(.pill(.quiet))
            Button("Lanjut", action: flow.carryOn).buttonStyle(.pill())
        }
    }
}

struct RecordingBrokenScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        FailedRecording(flow: flow, title: "Rekaman terputus", detail: "Acuan harus satu set utuh")
    }
}

struct RecordingShortScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        FailedRecording(flow: flow, title: "Baru \(flow.live.count) repetisi", detail: "Acuan perlu minimal \(Method.referenceReps).")
    }
}

private struct FailedRecording: View {
    let flow: WorkoutFlow
    let title: String
    let detail: String

    var body: some View {
        WatchScreen(title: "Acuan") {
            VStack(spacing: CGFloat(14).scaled) {
                Ribbon(heights: flow.liveHeights, total: Method.referenceReps).frame(height: CGFloat(52).scaled)
                Message(title: title, detail: detail)
            }
        } actions: {
            Button("Nanti", action: flow.skipRecording).buttonStyle(.pill(.quiet))
            Button("Ulang", action: flow.startAgain).buttonStyle(.pill())
        }
    }
}

struct ReferenceDoneScreen: View {
    let title: String
    let detail: String
    let next: () -> Void

    var body: some View {
        WatchScreen {
            VStack(spacing: CGFloat(14).scaled) {
                DoneMark()
                Message(title: title, detail: detail, alignment: .center)
            }
        } actions: {
            Button("Mulai latihan", action: next).buttonStyle(.pill())
        }
    }
}
