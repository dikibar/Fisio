import SwiftUI

struct ResultScreen: View {
    let flow: WorkoutFlow
    let set: WorkoutSet

    private var isLast: Bool {
        guard let item = flow.book.plan?.items.first(where: { $0.exercise == set.movement.exercise }) else { return true }
        return Assignment.next(for: item, doneToday: flow.today) == nil
    }

    var body: some View {
        WatchScreen(title: flow.setTitle) {
            Button { flow.show(.correct(set.id)) } label: {
                if set.reachedText != nil {
                    AngleResult(set: set)
                } else if set.outcome == .similar || set.outcome == .different {
                    ComparedResult(set: set)
                } else {
                    CountedResult(set: set)
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Ketuk untuk mengoreksi atau menghapus")
            .accessibilityAddTraits(.isButton)
        } actions: {
            Button(isLast ? "Selesai" : "Set berikutnya") { flow.afterResult(set.id) }.buttonStyle(.pill(isLast ? .dark : .main))
        }
    }
}

private struct AngleResult: View {
    let set: WorkoutSet

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("\(set.reachedReps ?? 0) dari \(set.angles?.count ?? 0)").font(.app(30, .semibold, relativeTo: .title2)).lineLimit(1).minimumScaleFactor(0.7)
                EditMark()
            }
            Text((set.corrected == nil ? "repetisi " : "") + "sampai \(set.movement.exercise.placeText(set.targetAngle ?? 0))" + (set.corrected.map { ", dikoreksi jadi \($0)" } ?? "")).font(.app(15, relativeTo: .subheadline))
                .lineLimit(1).minimumScaleFactor(0.7)
            AngleRibbon(set: set)
                .frame(minHeight: 18, idealHeight: 18, maxHeight: CGFloat(50).scaled)      // gives way to the words on a small Watch
                .padding(.vertical, 2)
            HStack(spacing: 6) {
                if set.outcome == .similar || set.outcome == .different { OutcomeBadge(outcome: set.outcome).accessibilityHidden(true) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(set.meanText ?? "").font(.app(17, .semibold, relativeTo: .headline))
                    Text(set.resultTitle).font(.app(15, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                }
                .lineLimit(1).minimumScaleFactor(0.6)      // the result is never cut off
            }
        }
        .foregroundStyle(.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ComparedResult: View {
    let set: WorkoutSet

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(set.similarReps.map { "\($0) dari \(set.heights.count)" } ?? "\(set.reps) repetisi")
                    .font(.app(28, .semibold, relativeTo: .title2))
                    .lineLimit(1).minimumScaleFactor(0.7)
                EditMark()
            }
            Ribbon(heights: set.heights, staggered: true)
                .frame(minHeight: 18, idealHeight: 18, maxHeight: CGFloat(40).scaled)      // gives way to the words on a small Watch
                .padding(.horizontal, 2)
            HStack(spacing: 6) {
                OutcomeBadge(outcome: set.outcome).accessibilityHidden(true)
                Message(title: set.resultTitle, detail: set.shortRepsText ?? "Target \(set.target)", lines: 2)      // the result is never cut off
            }
        }
        .foregroundStyle(.ink)
    }
}

/// Shows that the result can be tapped to correct or delete it.
private struct EditMark: View {
    var body: some View {
        Image(systemName: "pencil").font(.system(size: CGFloat(14).scaled, weight: .bold)).foregroundStyle(.ink)
            .frame(width: CGFloat(28).scaled, height: CGFloat(28).scaled)
            .background(.quiet, in: .circle)
            .accessibilityHidden(true)      // the button has a hint
    }
}

private struct CountedResult: View {
    let set: WorkoutSet

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                BigNumber(value: set.reps, size: CGFloat(72).scaled)
                EditMark()
            }
            if set.outcome == .noReference {
                Message(title: "repetisi", detail: "Belum ada acuan", alignment: .center)
            } else {
                Message(title: "Hanya dihitung", detail: "Belum bisa dibandingkan", alignment: .center)
            }
        }
        .foregroundStyle(.ink)
    }
}

struct CorrectScreen: View {
    let flow: WorkoutFlow
    let set: WorkoutSet
    @State private var reps: Double

    init(flow: WorkoutFlow, set: WorkoutSet) {
        self.flow = flow
        self.set = set
        _reps = State(initialValue: Double(set.reps))
    }

    var body: some View {
        WatchScreen(title: "Repetisi") {
            HStack {
                StepButton(symbol: "minus", label: "Kurangi") { reps = max(1, reps - 1) }
                BigNumber(value: Int(reps.rounded()), size: 64).frame(maxWidth: .infinity)
                    .accessibilityLabel("\(Int(reps.rounded())) repetisi")
                StepButton(symbol: "plus", label: "Tambah") { reps = min(99, reps + 1) }
            }
            .focusable()
            .digitalCrownRotation($reps, from: 1, through: 99, by: 1, sensitivity: .low)
        } actions: {
            Button { flow.show(.confirmDelete(set.id)) } label: { Image(systemName: "trash") }
                .buttonStyle(.pill(.quiet)).frame(width: 54)
                .accessibilityLabel("Hapus set")
            Button("Simpan") { flow.correct(set.id, to: Int(reps.rounded())) }.buttonStyle(.pill(.dark))
        }
    }
}

private struct StepButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
                .frame(width: CGFloat(46).scaled, height: CGFloat(46).scaled)
                .background(.quiet, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct ConfirmDeleteScreen: View {
    let flow: WorkoutFlow
    let set: WorkoutSet

    var body: some View {
        WatchScreen(title: flow.setTitle) {
            VStack(spacing: CGFloat(14).scaled) {
                Ribbon(heights: set.heights, total: set.target).frame(height: CGFloat(44).scaled)
                Message(title: "Hapus set ini?", detail: "\(set.reps) repetisi akan hilang")
            }
        } actions: {
            Button("Batal") { flow.show(.result(set.id)) }.buttonStyle(.pill(.quiet))
            Button("Hapus") { flow.delete(set.id) }.buttonStyle(.pill(.danger))
        }
    }
}

struct ExerciseDoneScreen: View {
    let flow: WorkoutFlow
    let exercise: Exercise

    var body: some View {
        let sets = flow.today.filter { $0.movement.exercise == exercise }
        WatchScreen(title: "\(sets.count) set selesai") {
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(sets) { set in SetRow(number: flow.today.number(of: set), set: set, showsSide: Set(sets.map(\.movement)).count > 1) }
                }
            }
            .scrollIndicators(.hidden)
        } actions: {
            Button(flow.isAllDone ? "Selesai" : "Latihan lain", action: flow.afterExercise).buttonStyle(.pill(.dark))
        }
    }
}

private struct SetRow: View {
    let number: Int
    let set: WorkoutSet
    let showsSide: Bool

    var body: some View {
        HStack(spacing: 8) {
            Text(showsSide ? "\(number) \(set.movement.side.title.prefix(2))" : "\(number)").font(.app(17, .semibold))
            Ribbon(heights: set.heights, showsBase: false).frame(height: CGFloat(26).scaled)
            OutcomeBadge(outcome: set.outcome)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.quiet, in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Set \(number), \(set.movement.side.lower), \(set.reps) repetisi, \(set.resultTitle)")
    }
}

struct AllDoneScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        let different = flow.today.count { $0.outcome == .different }
        WatchScreen(title: "Hari ini") {
            VStack(spacing: CGFloat(14).scaled) {
                HStack(spacing: 8) {
                    ForEach(flow.book.plan?.items ?? []) { item in
                        ExerciseThumbnail(exercise: item.exercise, side: item.movements.first?.side ?? .right, size: CGFloat(52).scaled)
                            .overlay(alignment: .bottomTrailing) { OutcomeBadge(outcome: outcome(of: item), size: CGFloat(22).scaled).offset(x: 4, y: 6) }
                    }
                }
                .accessibilityHidden(true)
                Message(title: "Semua selesai", detail: "\(flow.today.count) set" + (different > 0 ? ", \(different) berbeda" : ""), alignment: .center)
            }
        } actions: {
            Button("Tutup", action: flow.goHome).buttonStyle(.pill(.dark))
        }
    }

    /// The sign always means the comparison, so one set that differs shows on its exercise.
    private func outcome(of item: PlanItem) -> WorkoutSet.Outcome {
        let outcomes = flow.today.filter { $0.movement.exercise == item.exercise }.map(\.outcome)
        return outcomes.contains(.different) ? .different : outcomes.contains(.similar) ? .similar : .countedOnly
    }
}
