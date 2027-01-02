import SwiftUI

struct SetScreen: View {
    private enum Question: Identifiable {
        case correct, delete
        var id: Self { self }
    }

    let diary: TrainingDiary
    let id: UUID
    @State private var question: Question?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let set = diary.set(id) {
            let number = diary.sets.number(of: set), canRecord = set.outcome == .noReference && diary.reference(for: set.movement) == nil
                && diary.plan?.trains(set.movement) == true
            let details = SetDetails(set: set, reference: diary.reference(set.referenceID), history: history(set))
            Group {
                if set.reachedText != nil {      // the angles say more than the picture
                    ScrollView { details.padding(.horizontal, 24).padding(.bottom, 16) }.background(.white)
                } else {
                    PicturePage(height: 444) { SetPicture(set: set) } content: { details }
                }
            }
            .bottomActions(on: .white) {
                if canRecord {
                    NavigationLink("Rekam acuan di jam", value: Route.record(set.movement)).buttonStyle(.pill(.dark))
                }
                Button("Koreksi jumlah") { question = .correct }.buttonStyle(.pill(canRecord ? .quiet : .dark))
            }
            .barTitle("\(set.movement.exercise.title), set \(number)")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Hapus set", systemImage: "trash") { question = .delete } }
            }
            .sheet(item: $question) { question in
                switch question {
                case .correct:
                    CorrectSheet(set: set) {
                        diary.correct(id, to: $0)
                        Feedback.saved()
                    }
                case .delete:
                    DeleteSheet(number: number) {
                        diary.delete(id)
                        Feedback.saved()
                        dismiss()
                    }
                }
            }
        } else {
            ContentUnavailableView("Set ini sudah dihapus", systemImage: "trash")
        }
    }

    /// This set and the ones before it, along the reference. Empty when this one has no place there.
    private func history(_ set: WorkoutSet) -> [WorkoutSet] {
        guard set.deviation != nil else { return [] }
        return diary.sets.filter { $0.movement == set.movement && $0.deviation != nil && $0.start <= set.start }.suffix(7)
    }
}

private struct SetPicture: View {
    let set: WorkoutSet

    var body: some View {
        // The arm drawing says how high the arm came. That is only shown when single reps are judged.
        if let similar = set.similarReps, set.movement.exercise == .forwardElevation {
            ArmScene(side: set.movement.side, isLower: similar < set.heights.count)
        } else {
            ExerciseScene(movement: set.movement)
        }
    }
}

/// Large picture of an exercise, with the working muscle in the middle.
struct ExerciseScene: View {
    let movement: Movement

    var body: some View {
        PlacedPicture(picture: .exercise(movement.exercise), side: movement.side, rect: rect)
    }

    private var rect: CGRect {
        switch movement.exercise {
        case .forwardElevation: CGRect(x: 20, y: -6, width: 480, height: 524)
        case .externalRotation: CGRect(x: -80, y: -6, width: 460, height: 502)
        case .trapeziusRow: CGRect(x: -30, y: 0, width: 460, height: 502)
        }
    }
}

private struct SetDetails: View {
    let set: WorkoutSet
    let reference: ReferenceSummary?
    let history: [WorkoutSet]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let reached = set.reachedText {
                TitleBlock(title: reached, detail: set.fadingText ?? "")
                AngleChart(set: set).padding(.top, 8)
                SectionTitle(set.meanText ?? "", detail: "Perkiraan dari sensor jam" + (set.movement.exercise == .externalRotation ? ", dihitung dari posisi awalmu" : ""))
            } else {
                TitleBlock(title: title)
                Ribbon(heights: set.heights, staggered: true).frame(height: 68).padding(.horizontal, -8)
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(set.repsText).font(.app(17, .semibold)).foregroundStyle(.ink)
                    if set.corrected != nil {
                        Text("Dikoreksi. Jam menghitung \(set.counted).").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                    }
                }
                Spacer()
                OutcomeChip(outcome: set.outcome, text: set.resultTitle)
            }
            Text(explanation).foregroundStyle(.inkSoft).fixedSize(horizontal: false, vertical: true)
            if !history.isEmpty {
                SectionTitle("Kelurusan set ini", detail: "Makin lurus pitanya, makin dekat dengan acuanmu").padding(.top, 14)
                GeometryReader { space in
                    ReferenceThread(stops: ReferenceThread.evenly(history, width: space.size.width), highlighted: [set.id])
                }
                .frame(height: 150)
                .padding(.horizontal, -24)
                .accessibilityElement()
                .accessibilityLabel(set.straightnessText ?? "")
            }
        }
        .padding(.top, 8)
    }

    private var title: String {
        if let similar = set.similarReps, similar == set.heights.count { return "Semua repetisi mirip acuan" }
        if let short = set.shortRepsText { return "\(short.prefix(1).uppercased())\(short.dropFirst())" }
        switch set.outcome {
        case .similar: return "Gerakan set ini mirip acuan"
        case .different: return "Gerakan set ini berbeda dari acuan"
        case .noReference, .countedOnly: return "Set ini hanya dihitung"
        }
    }

    private var explanation: String {
        switch set.outcome {
        case .similar: "Dibandingkan dengan acuan\(reference.map { " \($0.recorded.dayMonth)" } ?? "mu")."
        case .different: "Tunjukkan set ini saat bertemu fisioterapis."
        case .noReference: "Rekam acuan supaya set berikutnya bisa dibandingkan."
        case .countedOnly: "Rekamannya terputus atau terlalu pendek untuk dibandingkan."
        }
    }
}

/// The furthest angle of every rep against the target.
private struct AngleChart: View {
    let set: WorkoutSet

    var body: some View {
        let angles = set.angles ?? [], exercise = set.movement.exercise
        VStack(alignment: .trailing, spacing: 8) {
            Text(exercise.targetText(set.targetAngle ?? 0)).font(.app(15, .semibold, relativeTo: .subheadline)).foregroundStyle(.action)
            AngleRibbon(set: set).containerRelativeFrame(.vertical) { height, _ in min(270, height * 0.36) }
            if angles.count <= 15 {      // more would be too narrow to read
                HStack(spacing: 0) {
                    ForEach(Array(angles.enumerated()), id: \.offset) { i, angle in
                        VStack(spacing: 2) {
                            Text(exercise.angleText(angle)).font(.app(12, .semibold, relativeTo: .caption)).foregroundStyle(.ink)
                            Text("\(i + 1)").font(.app(12, relativeTo: .caption)).foregroundStyle(.inkSoft)
                        }
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity)
                    }
                }
                .dynamicTypeSize(.large)      // part of the picture, read out below
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(exercise.targetText(set.targetAngle ?? 0)). Sudut tiap repetisi: \(angles.map(exercise.placeText).joined(separator: ", "))")
    }
}

private struct CorrectSheet: View {
    let set: WorkoutSet
    let save: (Int) -> Void
    @State private var reps: Int
    @Environment(\.dismiss) private var dismiss

    init(set: WorkoutSet, save: @escaping (Int) -> Void) {
        self.set = set
        self.save = save
        _reps = State(initialValue: set.reps)
    }

    var body: some View {
        SheetCard(title: "Koreksi jumlah", detail: "Hasil perbandingan set ini tidak berubah.") {
            HStack {
                RoundStep(symbol: "minus", isEnabled: reps > 1) { reps -= 1 }.accessibilityLabel("Kurangi")
                NumberText(value: reps, size: 84).frame(maxWidth: .infinity).accessibilityLabel("\(reps) repetisi")
                RoundStep(symbol: "plus", isEnabled: reps < 99) { reps += 1 }.accessibilityLabel("Tambah")
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        } actions: {
            Button("Simpan") {
                save(reps)
                dismiss()
            }
            .buttonStyle(.pill(.dark))
            Button("Batal") { dismiss() }.buttonStyle(.pill(.quiet))
        }
    }
}

private struct DeleteSheet: View {
    let number: Int
    let delete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetCard(title: "Hapus set \(number)?", detail: "Set ini hilang dari iPhone dan Apple Watch, dan tidak bisa dikembalikan.") {} actions: {
            Button("Hapus set") {
                dismiss()
                delete()
            }
            .buttonStyle(.pill(.danger))
            Button("Batal") { dismiss() }.buttonStyle(.pill(.quiet))
        }
    }
}
