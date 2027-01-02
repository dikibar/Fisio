import SwiftUI

struct ReferenceListScreen: View {
    let diary: TrainingDiary
    /// False when it was opened from another screen instead of its tab.
    var isRoot = true

    /// Planned movements, then references of exercises that were stopped.
    private var movements: [Movement] {
        let planned = diary.plan?.items.flatMap(\.movements) ?? []
        return planned + diary.references.map(\.movement).filter { !planned.contains($0) }
    }

    var body: some View {
        Group {
            if diary.references.isEmpty {
                NoReferences(first: movements.first)
            } else {
                RootPage(showsBar: !isRoot) {
                    VStack(alignment: .leading, spacing: 12) {
                        RootHeader(title: "Acuan", action: ("Rencana", "Rencana", .plan))
                        Text("Contoh gerakanmu sendiri, direkam bersama fisioterapis.").foregroundStyle(.inkSoft)
                            .fixedSize(horizontal: false, vertical: true).padding(.bottom, 8)
                        ForEach(movements, id: \.self) { movement in
                            ReferenceCard(movement: movement, reference: diary.reference(for: movement))
                        }
                    }
                    .padding(.horizontal, 24).padding(.bottom, 12)
                }
                .background(.backdrop)
            }
        }
        .barTitle("")
        .toolbar {
            if diary.references.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: Route.plan) { Text("Rencana").font(.app(17, .semibold)) }
                }
            }
        }
    }
}

private struct ReferenceCard: View {
    let movement: Movement
    let reference: ReferenceSummary?

    var body: some View {
        NavigationLink(value: reference == nil ? Route.record(movement) : .reference(movement)) {
            ExerciseCard(movement: movement) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(movement.exercise.title).font(.app(22, .semibold, relativeTo: .title2)).foregroundStyle(.ink)
                        .modifier(BesidePicture(width: 140))
                    Text("\(reference.map { $0.recorded.dayMonth } ?? "Belum direkam"), \(movement.side.lower)")
                        .font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
                    Spacer(minLength: 16)
                    if let reference {
                        Ribbon(heights: reference.heights, showsBase: false).frame(width: 96, height: 40)
                    } else {
                        Label("Rekam di jam", systemImage: "applewatch").font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.white)
                            .padding(.horizontal, 14).frame(minHeight: 44).background(.ink, in: .capsule)
                    }
                }
                .multilineTextAlignment(.leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

private struct NoReferences: View {
    let first: Movement?

    var body: some View {
        PicturePage(height: 444) {
            ArmScene(side: first?.side ?? .right)
        } content: {
            VStack(spacing: 28) {
                TitleBlock(title: "Belum ada acuan",
                           detail: "Acuan adalah contoh gerakanmu sendiri. Rekam satu set di jam saat didampingi fisioterapis.")
                if let first { NavigationLink("Rekam di jam", value: Route.record(first)).buttonStyle(.pill(.dark)) }
            }
        }
    }
}

struct ReferenceScreen: View {
    let diary: TrainingDiary
    let movement: Movement
    let onReplace: () -> Void
    @State private var asksToReplace = false

    var body: some View {
        if let reference = diary.reference(for: movement) {
            let used = diary.sets.count { $0.referenceID == reference.id && ($0.outcome == .similar || $0.outcome == .different) }
            PicturePage(height: 444) {
                if movement.exercise == .forwardElevation { ArmScene(side: movement.side) } else { ExerciseScene(movement: movement) }
            } content: {
                VStack(alignment: .leading, spacing: 26) {
                    TitleBlock(title: reference.recorded.fullDay,
                               detail: "\(reference.reps) repetisi, lengan \(movement.side.lower). " + (used > 0 ? "Sudah dipakai untuk membandingkan \(used) set." : "Belum dipakai untuk membandingkan."))
                    Ribbon(heights: reference.heights, staggered: true).frame(height: 68).padding(.horizontal, -8)
                    Text("Hasil lama tetap memakai acuan ini walau kamu menggantinya.")
                        .font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                }
                .padding(.top, 10)
            }
            .bottomActions(on: .white) {
                if diary.plan?.trains(movement) == true {       // the Watch only offers planned exercises
                    Button("Ganti acuan") { asksToReplace = true }.buttonStyle(.pill(.quiet))
                }
            }
            .barTitle(movement.exercise.title)      // the arm is below: both do not fit next to the guide
            .guideLink(movement)
            .sheet(isPresented: $asksToReplace) {
                SheetCard(title: "Ganti acuan \(reference.recorded.dayMonth)?",
                          detail: "Acuan lama tetap dipakai sampai yang baru selesai direkam di jam bersama fisioterapis.") {} actions: {
                    Button("Ganti acuan") {
                        asksToReplace = false
                        onReplace()
                    }
                    .buttonStyle(.pill(.dark))
                    Button("Batal") { asksToReplace = false }.buttonStyle(.pill(.quiet))
                }
            }
        } else {
            ContentUnavailableView("Acuan ini sudah tidak ada", systemImage: "person")
        }
    }
}

/// Asks the Watch to offer a recording, and shows when it is done.
struct RecordOnWatchScreen: View {
    let diary: TrainingDiary
    let movement: Movement
    @State private var old: ReferenceSummary?
    @State private var hasAsked = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let current = diary.reference(for: movement), isDone = hasAsked && current != nil && current != old
        ScrollView {
            VStack(spacing: 24) {
                WatchFrame {
                    WatchMock(movement: movement, title: "Rekam acuan", detail: "Minimal \(Method.referenceReps) repetisi",
                              buttons: [("Nanti", .quiet), ("Rekam", .main)])
                }
                .padding(.top, 8)
                TitleBlock(title: isDone ? "Acuan baru tersimpan" : "Rekam di Apple Watch")
                VStack(spacing: 26) {
                    IconRow(symbol: "applewatch", title: "Buka \(movement.exercise.title) di jam", detail: "Ajakan merekam muncul setelah jam terhubung", trailing: isDone ? .done : .none)
                    IconRow(symbol: "waveform.path.ecg", title: "Rekam minimal \(Method.referenceReps) repetisi", detail: "Bersama fisioterapis, lengan \(movement.side.lower)",
                            trailing: isDone ? .done : .none)
                    if let old, !isDone {
                        IconRow(symbol: "person", title: "Acuan \(old.recorded.dayMonth)", detail: "Masih dipakai sampai selesai")
                    } else if let current, isDone {
                        IconRow(symbol: "person", title: "Acuan \(current.recorded.dayMonth)", detail: "\(current.reps) repetisi", trailing: .done)
                    }
                }
                .padding(18).card()
            }
            .padding(.horizontal, 24)
        }
        .background { ZStack { Color.backdrop; Glow(center: UnitPoint(x: 0.5, y: 0.2)) }.ignoresSafeArea() }
        .bottomActions {
            if isDone {
                Button("Selesai") { dismiss() }.buttonStyle(.pill(.dark))
            } else {
                Button(old == nil ? "Nanti saja" : "Batal mengganti") {
                    diary.cancelReferenceRequest()
                    dismiss()
                }
                .buttonStyle(.pill(.quiet))
            }
        }
        .barTitle(old == nil ? "Rekam acuan" : "Ganti acuan")
        .guideLink(movement)
        .onAppear {
            guard !hasAsked else { return }
            hasAsked = true
            old = diary.reference(for: movement)
            diary.askForReference(movement)
        }
    }
}
