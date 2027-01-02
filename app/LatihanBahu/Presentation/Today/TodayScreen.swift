import SwiftUI

/// What the user is doing now, and how far along they are: today, compared with the reference, and this week.
struct TodayScreen: View {
    let diary: TrainingDiary
    var now = Date.now
    @Binding var focus: Movement?
    let openHistory: () -> Void

    var body: some View {
        let today = diary.sets.on(now)
        if let plan = diary.plan, let current = plan.items.first(where: { $0.exercise == focus?.exercise }) ?? plan.current(today: today) {
            let next = Assignment.next(for: current, doneToday: today)
            let movement = next?.movement ?? today.last { $0.movement.exercise == current.exercise }?.movement ?? current.movements[0]
            RootPage {
                VStack(spacing: 0) {
                    ExerciseStage(movement: movement, target: diary.targetAngle(for: movement),
                                  last: diary.sets.last { $0.movement == movement && $0.meanAngle != nil }?.meanAngle,
                                  status: next.map(status) ?? "Selesai untuk hari ini")
                    VStack(alignment: .leading, spacing: 34) {
                        if today.isEmpty { StartOnWatch(isPlanOnWatch: diary.isPlanOnWatch) }      // first, so a small iPhone shows it too
                        DayProgress(items: plan.items, today: today, current: current.exercise) { focus = $0 }
                        StraightnessSummary(sets: diary.sets.filter { $0.movement == movement }, arm: current.movements.count > 1 ? movement.side : nil) {
                            focus = movement
                            openHistory()
                        }
                        ForPhysiotherapist(diary: diary)
                        WeekView(week: diary.sets.week(of: now), today: now)
                    }
                    .padding(.horizontal, 24).padding(.top, 30).padding(.bottom, 28)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .background(.white)
        } else {
            RootPage {
                VStack(spacing: 32) {
                    NoPlan()
                    ForPhysiotherapist(diary: diary)      // what is left to discuss stays reachable
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
            .frame(maxWidth: .infinity)
            .background(.backdrop)
        }
    }

    private func status(_ next: Assignment) -> String {
        "Set \(next.number) dari \(next.sets), lengan \(next.movement.side.lower), \(next.target) repetisi"
    }
}

/// The target of the exercise, and where the arm came in the last set.
private struct ExerciseStage: View {
    let movement: Movement
    let target: Double
    /// Mean of the last set, or nil before the first.
    let last: Double?
    let status: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let exercise = movement.exercise, isRight = movement.side == .right
        VStack(alignment: .leading, spacing: 0) {
            RootHeader(title: exercise.title, action: ("Cara gerak", "Cara gerak \(exercise.title)", .guide(movement)))
                .padding(.horizontal, 24)
            if textSize.isAccessibilitySize { words.padding(.horizontal, 24).padding(.top, 14) }      // beside the picture it would cover the arm
            AngleScene(movement: movement, angle: last, target: target, still: last, radius: 0.76, fill: .glow, square: exercise.phoneSquare)
                .containerRelativeFrame(.vertical) { height, _ in min(440, height * 0.5) }
                .overlay(alignment: isRight ? .bottomTrailing : .bottomLeading) {
                    if !textSize.isAccessibilitySize {
                        words.multilineTextAlignment(isRight ? .trailing : .leading).padding(.horizontal, 24).padding(.bottom, exercise == .externalRotation ? 4 : 44)
                            .shadow(color: .white, radius: 3).shadow(color: .white, radius: 6)
                    }
                }
                .overlay {
                    if isTargetAtLine {
                        GeometryReader { space in
                            targetText.shadow(color: .white, radius: 3).padding(.horizontal, 24)
                                .frame(width: space.size.width, height: space.size.height * 0.25, alignment: isRight ? .bottomTrailing : .bottomLeading)
                        }
                    }
                }
                .id(movement)
                .transition(.opacity)
            Text(status).font(.app(24, .semibold, relativeTo: .title2)).tracking(-0.4).foregroundStyle(.ink)
                .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 24).padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: movement)
    }

    /// A raised arm ends near the top, so its target stands there.
    private var isTargetAtLine: Bool { movement.exercise == .forwardElevation && !textSize.isAccessibilitySize }
    private var targetText: some View {
        Text(movement.exercise.targetText(target)).font(.app(20, .semibold, relativeTo: .title3)).foregroundStyle(.action)
    }

    private var words: some View {
        VStack(alignment: textSize.isAccessibilitySize || movement.side == .left ? .leading : .trailing, spacing: 0) {
            if !isTargetAtLine { targetText }
            if let last {
                Text(movement.exercise.angleText(last)).font(.app(84, .semibold, relativeTo: .largeTitle)).tracking(-2).foregroundStyle(.ink)
                    .padding(.vertical, -6)
                Text(["perkiraan rata-rata set terakhir", movement.exercise.angleSide(last)].compactMap(\.self).joined(separator: ", "))
                    .font(.app(15, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

extension Exercise {
    /// Where the picture stands in the large scenes of the iPhone.
    func phoneSquare(_ scene: CGSize) -> CGRect {
        let joint = guidePoints[0], side = scene.height * (self == .externalRotation ? 0.92 : 1.05)      // its neck stands higher
        let (pivot, x, y) = switch self {
        case .forwardElevation: (joint.shoulder, 0.235, 0.27)
        case .externalRotation: (joint.elbow, 0.36, 0.62)
        case .trapeziusRow: (joint.shoulder, 0.4, 0.24)
        }
        return CGRect(x: scene.width * x - pivot.x * side, y: scene.height * y - pivot.y * side, width: side, height: side)
    }
}

/// All sets of the day as one ribbon, cut where the exercise changes. Each piece also picks the exercise above.
private struct DayProgress: View {
    let items: [PlanItem]
    let today: [WorkoutSet]
    let current: Exercise
    let pick: (Movement) -> Void

    var body: some View {
        let progress = items.map { $0.progress(today) }, done = progress.reduce(0) { $0 + $1.done }, total = progress.reduce(0) { $0 + $1.total }
        VStack(alignment: .leading, spacing: 16) {
            Group {
                if today.isEmpty {
                    SectionTitle("Belum dimulai", detail: "\(total) set untuk hari ini")
                } else {
                    NavigationLink(value: Route.day(Calendar.current.startOfDay(for: today[0].start))) {
                        HStack(alignment: .top) {
                            SectionTitle(done == total ? "Semua set hari ini selesai" : "\(done) dari \(total) set hari ini")
                            Spacer(minLength: 12)
                            Chevron().padding(.top, 8)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            AdaptiveRow(alignment: .top, spacing: 4) {
                ForEach(items) { item in
                    let isCurrent = item.exercise == current, sets = item.progress(today)
                    Button { pick(Assignment.next(for: item, doneToday: today)?.movement ?? item.movements[0]) } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            Ribbon(heights: Array(repeating: 1, count: sets.done), total: sets.total, judged: false, staggered: true, showsBase: false)
                                .frame(height: 52)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.exercise.title).font(.app(15, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("\(sets.done) dari \(sets.total)").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft).lineLimit(1)
                            }
                            .multilineTextAlignment(.leading)
                            .padding(.leading, 4)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(isCurrent ? .quiet : .clear, in: .rect(cornerRadius: 24))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(item.exercise.title), \(sets.done) dari \(sets.total) set")
                    .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding(.horizontal, -8)
        }
    }
}

/// The last sets of this exercise along the reference.
private struct StraightnessSummary: View {
    let sets: [WorkoutSet]
    /// Named when the plan trains both.
    let arm: Side?
    let open: () -> Void

    var body: some View {
        let recent = Array(sets.filter { $0.outcome == .similar || $0.outcome == .different }.suffix(9)), drawn = recent.filter { $0.deviation != nil }
        if let latest = recent.last {
            let name = latest.movement.exercise.title + (arm.map { ", lengan \($0.lower)" } ?? "")
            let title = "\(Stretch(sets: recent).similar) dari \(recent.count) set mirip acuan"
            Button(action: open) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        SectionTitle(title, detail: "\(name), \(recent.count) set terakhir." + (drawn.isEmpty ? "" : " Makin lurus pitanya, makin dekat."))
                        Spacer(minLength: 12)
                        Chevron().padding(.top, 8)
                    }
                    if !drawn.isEmpty {
                        GeometryReader { space in
                            ReferenceThread(stops: ReferenceThread.evenly(drawn, width: space.size.width), highlighted: [latest.id])
                        }
                        .frame(height: 120)
                        .padding(.horizontal, -24)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name): \(title), dari \(recent.count) set terakhir. Lihat riwayat")
            .accessibilityAddTraits(.isButton)
        }
    }
}

/// One fold for each set of the week.
private struct WeekView: View {
    let week: [(day: Date, count: Int)]
    let today: Date

    var body: some View {
        let total = week.reduce(0) { $0 + $1.count }, days = week.count { $0.count > 0 }, most = max(6, week.map(\.count).max() ?? 0)
        VStack(alignment: .leading, spacing: 18) {
            SectionTitle("\(total) set minggu ini", detail: days == 0 ? "Belum ada hari latihan" : "\(days) hari latihan")
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(week, id: \.day) { day, count in
                    let isToday = Calendar.current.isDate(day, inSameDayAs: today)
                    VStack(spacing: 8) {
                        VStack(spacing: 2) {
                            ForEach(0..<count, id: \.self) { i in
                                Slat().fill(i.isMultiple(of: 2) ? AnyShapeStyle(.action) : AnyShapeStyle(.action.opacity(0.72)))
                                    .frame(height: max(4, 96 / CGFloat(most) - 2))
                            }
                            if count == 0 { Slat().fill(.ink.opacity(0.1)).frame(height: 5) }
                        }
                        Text(day.weekday).font(.app(13, isToday ? .bold : .medium, relativeTo: .caption)).foregroundStyle(isToday ? .white : .ink)
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .background(isToday ? .ink : .clear, in: .capsule)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(total) set minggu ini. " + week.filter { $0.count > 0 }.map { "\($0.day.dayTitle), \($0.count) set" }.joined(separator: ". "))
    }

    /// A band that leans like the folds of the ribbon.
    private struct Slat: Shape {
        func path(in rect: CGRect) -> Path {
            let lean = min(5, rect.height * 0.5)
            return Path {
                $0.addLines([CGPoint(x: 0, y: lean), CGPoint(x: rect.maxX, y: 0), CGPoint(x: rect.maxX, y: rect.maxY - lean), CGPoint(x: 0, y: rect.maxY)])
                $0.closeSubpath()
            }
        }
    }
}

private struct StartOnWatch: View {
    let isPlanOnWatch: Bool

    var body: some View {
        NavigationLink(value: Route.connect) {
            DarkBar(title: "Mulai dari Apple Watch", detail: isPlanOnWatch ? "Rencana sudah ada di jam" : "Rencana belum sampai di jam", symbol: "applewatch")
        }
        .buttonStyle(.plain)
    }
}

/// Covers every exercise since the last visit, unlike the numbers of one exercise above it, so it says so.
private struct ForPhysiotherapist: View {
    let diary: TrainingDiary

    var body: some View {
        let toDiscuss = diary.setsToDiscuss.count
        if toDiscuss > 0 {
            NavigationLink(value: Route.visit) {
                DarkBar(title: "\(toDiscuss) set berbeda untuk dibahas",
                        detail: "Semua latihan, sejak \(diary.lastVisit.map { "kontrol \($0.shortDay)" } ?? "mulai latihan")", symbol: "arrow.right")
            }
            .buttonStyle(.plain)
        } else if !diary.setsSinceVisit.isEmpty {
            NavigationLink(value: Route.visit) {
                DarkBar(title: "Untuk fisioterapis", detail: "Tidak ada set yang berbeda", symbol: "arrow.right")
            }
            .buttonStyle(.plain)
        }
    }
}

private struct NoPlan: View {
    var body: some View {
        VStack(spacing: 24) {
            TitleBlock(title: "Belum ada latihan", detail: "Semua latihan sudah dihentikan. Tambah lagi dari rencana.")
            NavigationLink("Buka rencana", value: Route.plan).buttonStyle(.pill(.dark))
        }
        .padding(.top, 60)
    }
}
