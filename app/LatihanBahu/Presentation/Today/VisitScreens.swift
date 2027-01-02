import SwiftUI

/// Sets that differ from the reference, to talk about with the physiotherapist. Nothing is sent.
struct VisitScreen: View {
    let diary: TrainingDiary
    let onDiscussed: (_ sets: Int, _ lastVisit: Date?) -> Void

    var body: some View {
        if diary.setsToDiscuss.isEmpty {
            NothingToDiscuss(sets: diary.setsSinceVisit, lastVisit: diary.lastVisit)
        } else {
            SetsToDiscuss(diary: diary, onDiscussed: onDiscussed)
        }
    }
}

private struct SetsToDiscuss: View {
    let diary: TrainingDiary
    let onDiscussed: (_ sets: Int, _ lastVisit: Date?) -> Void

    var body: some View {
        let sets = Array(diary.setsToDiscuss.reversed())
        ScrollView {
            VStack(spacing: 12) {
                TitleBlock(title: "\(sets.count) set untuk dibahas",
                           detail: diary.lastVisit.map { "Sejak kontrol \($0.dayMonth)" } ?? "Sejak mulai latihan").padding(.bottom, 8)
                ForEach(sets) { set in
                    NavigationLink(value: Route.set(set.id)) { DiscussCard(set: set, number: diary.sets.number(of: set)) }.buttonStyle(.plain)
                }
                Text("Tunjukkan layar ini saat kontrol. Tidak ada yang dikirim.").foregroundStyle(.inkSoft)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 14)
            }
            .padding(.horizontal, 24)
        }
        .background { ZStack { Color.backdrop; Glow(center: UnitPoint(x: 0.5, y: 0)) }.ignoresSafeArea() }
        .bottomActions {
            Button("Tandai sudah dibahas") {
                let before = diary.lastVisit
                diary.markDiscussed()
                Feedback.saved()
                onDiscussed(sets.count, before)
            }
            .buttonStyle(.pill(.dark))
        }
        .barTitle("Untuk fisioterapis")
    }
}

private struct DiscussCard: View {
    let set: WorkoutSet
    let number: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                ExerciseThumbnail(exercise: set.movement.exercise, side: set.movement.side)
                RowText(title: "\(set.movement.exercise.title), set \(number)", detail: "\(set.start.dayTitle), \(set.movement.side.lower)")
                Spacer(minLength: 0)
                Chevron()
            }
            Ribbon(heights: set.heights, showsBase: false).frame(height: 60)
            Text(set.shortRepsText ?? "\(set.reps) repetisi, berbeda dari acuan").font(.app(17, .semibold)).foregroundStyle(.ink)
        }
        .padding(18)
        .card()
        .accessibilityElement(children: .combine)
    }
}

private struct NothingToDiscuss: View {
    let sets: [WorkoutSet]
    let lastVisit: Date?

    var body: some View {
        PicturePage(height: 390, edge: .sheet) {
            ZStack {
                Color.backdrop
                PlacedPicture(picture: .plainTorso, rect: CGRect(x: -103, y: 44, width: 600, height: 450))
            }
        } content: {
            VStack(alignment: .leading, spacing: 26) {
                TitleBlock(title: "Tidak ada set yang berbeda",
                           detail: "\(sets.count) set \(lastVisit.map { "sejak kontrol \($0.dayMonth)" } ?? "sejak mulai latihan"). Jumlahnya tetap berguna untuk dibahas.")
                ForEach(Exercise.allCases) { exercise in
                    let own = sets.filter { $0.movement.exercise == exercise }
                    if !own.isEmpty { ExerciseTotal(exercise: exercise, sets: own) }
                }
            }
        }
        .barTitle("")
    }
}

private struct ExerciseTotal: View {
    let exercise: Exercise
    let sets: [WorkoutSet]

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ExerciseThumbnail(exercise: exercise, side: sets.last?.movement.side ?? .right, size: 60)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(exercise.title).font(.app(17, .semibold)).foregroundStyle(.ink)
                    Spacer()
                    Text("\(sets.count) set").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.ink)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 17, maximum: 17), spacing: 6)], alignment: .leading, spacing: 6) {
                    ForEach(sets) { _ in Capsule().fill(.action).frame(height: 11) }
                }
                .accessibilityHidden(true)
                if sets.allSatisfy({ $0.outcome == .noReference }) {
                    Text("Tanpa acuan").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct DiscussedScreen: View {
    let count: Int
    let onUndo: () -> Void
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                DoneMark(size: 96).frame(height: 180)
                TitleBlock(title: "\(count) set sudah dibahas", detail: "Dicatat \(Date.now.dayMonth). Semua set tetap ada di Riwayat.", alignment: .center)
                Button(action: onUndo) {
                    Text("Urungkan").font(.app(17, .semibold)).foregroundStyle(.ink)
                        .padding(.horizontal, 24).frame(minHeight: 44).background(.white, in: .capsule).contentShape(.capsule)
                }
                .accessibilityHint("Set kembali ke daftar untuk dibahas")
                VStack(alignment: .leading, spacing: 14) {
                    Text("Ada yang berubah?").font(.app(22, .semibold, relativeTo: .title3)).foregroundStyle(.ink)
                    VStack(spacing: 26) {
                        NavigationLink(value: Route.references) {
                            IconRow(symbol: "person", title: "Rekam acuan baru", detail: "Bila gerakan yang tepat berubah", trailing: .chevron)
                        }
                        NavigationLink(value: Route.plan) {
                            IconRow(symbol: "slider.horizontal.3", title: "Ubah target", detail: "Bila jumlah latihannya berubah", trailing: .chevron)
                        }
                    }
                    .padding(18).card()
                }
                .padding(.top, 20)
            }
            .padding(.horizontal, 24)
        }
        .background { ZStack { Color.backdrop; Glow(center: UnitPoint(x: 0.5, y: 0.2)) }.ignoresSafeArea() }
        .bottomActions {
            Button("Tidak ada yang berubah", action: onDone).buttonStyle(.pill(.dark))
        }
        .navigationBarBackButtonHidden()
        .barTitle("")
    }
}
