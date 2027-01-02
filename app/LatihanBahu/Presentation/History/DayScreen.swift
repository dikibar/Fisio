import SwiftUI

struct DayScreen: View {
    let diary: TrainingDiary
    let day: Date

    var body: some View {
        let sets = diary.sets.on(day)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TitleBlock(title: day.dayTitle, detail: sets.summary).padding(.bottom, 8)
                ForEach(sets.byDay().first?.movements ?? []) { group in
                    MovementSets(group: group, planned: planned(group.movement))
                }
                ForEach(untrained(sets), id: \.self) { exercise in
                    Text("\(exercise.title) belum dilatih hari ini.").foregroundStyle(.inkSoft).padding(.top, 8)
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 24)
        }
        .background(.backdrop)
        .barTitle("Rincian hari")
    }

    /// Only today can be measured against the plan: earlier plans are not kept.
    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    private func planned(_ movement: Movement) -> Int? {
        isToday ? diary.plan?.items.first { $0.movements.contains(movement) }?.sets : nil
    }

    private func untrained(_ sets: [WorkoutSet]) -> [Exercise] {
        guard isToday else { return [] }
        return (diary.plan?.items ?? []).map(\.exercise).filter { exercise in !sets.contains { $0.movement.exercise == exercise } }
    }
}

private struct MovementSets: View {
    let group: DaySets
    let planned: Int?

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 14) {
                ExerciseThumbnail(exercise: group.movement.exercise, side: group.movement.side)
                RowText(title: group.movement.exercise.title,
                        detail: "\(group.sets.count) \(planned.map { "dari \(max($0, group.sets.count)) " } ?? "")set, \(group.movement.side.lower)")
                Spacer(minLength: 0)
            }
            ForEach(Array(group.sets.enumerated()), id: \.element.id) { i, set in
                NavigationLink(value: Route.set(set.id)) {
                    SetLine(title: "Set \(i + 1)", set: set, target: set.target, showsChevron: true).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .card()
    }
}

struct SetLine: View {
    let title: String
    let set: WorkoutSet?
    let target: Int
    var showsChevron = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink).frame(minWidth: 40, alignment: .leading)
            if textSize.isAccessibilitySize {
                Spacer(minLength: 0)      // large words need the room of the drawing
            } else {
                Ribbon(heights: set?.heights ?? [], total: set == nil ? target : 0, showsBase: false).frame(height: 30)
            }
            Text(result).font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink).frame(minWidth: 56, alignment: .trailing)
            if let set, set.similarReps == nil { OutcomeBadge(outcome: set.outcome, size: 22) }
            if showsChevron { Chevron() }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var result: String {
        guard let set else { return "0 dari \(target)" }
        return set.similarReps.map { "\($0) mirip" } ?? "\(set.reps)"
    }
}
