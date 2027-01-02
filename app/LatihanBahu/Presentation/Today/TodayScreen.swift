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
                    ExerciseStage(day: now, movement: movement, status: next.map(status) ?? "Selesai untuk hari ini")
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
                    .background(.white, in: .rect(topLeadingRadius: 40, topTrailingRadius: 40))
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

/// The exercise itself, moving twice and then resting.
private struct ExerciseStage: View {
    let day: Date
    let movement: Movement
    let status: String
    @State private var clock = GuideClock()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RootHeader(title: day.dayTitle, isSmall: true, action: ("Rencana", "Rencana", .plan)).padding(.bottom, 10)
            Text(movement.exercise.title).font(.app(46, .semibold, relativeTo: .largeTitle)).tracking(-1)
                .foregroundStyle(.ink).lineLimit(2).minimumScaleFactor(0.6)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.isHeader)
            Text(status).font(.app(17)).foregroundStyle(.ink).padding(.top, 4)
            NavigationLink(value: Route.guide(movement)) {
                VStack(alignment: .leading, spacing: 0) {
                    if textSize.isAccessibilitySize { howTo.padding(.top, 14) }      // beside the picture it would cover the arm
                    GuideTimeline(clock: clock) { MovingShoulder(movement: movement, progress: $0.progress) }
                        .containerRelativeFrame(.vertical) { height, _ in min(290, height * 0.36) }     // the progress below must show too
                        .frame(maxWidth: .infinity)
                        .id(movement)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.94)))
                        .overlay(alignment: movement.side == .right ? .bottomTrailing : .bottomLeading) {      // the movement ends higher up
                            if !textSize.isAccessibilitySize { howTo.padding(.bottom, 14) }
                        }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Cara gerak \(movement.exercise.title)")
            .accessibilityHint(movement.exercise.guide.description)
            .accessibilityAddTraits(.isButton)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                Color.backdrop.padding(.top, -900)      // also where the page is pulled down
                Glow(center: UnitPoint(x: movement.side == .right ? 0.35 : 0.65, y: 0.5)).padding(.top, -100)
            }
            .padding(.bottom, -44)
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: movement)
        .task(id: movement) {
            clock = GuideClock()
            if !reduceMotion { try? await Task.sleep(for: .seconds(GuideMoment.duration + GuideMoment.seconds(at: 1) + 0.3)) }
            if !Task.isCancelled { clock.hold(1) }
        }
    }

    private var howTo: some View {
        Label("Cara gerak", systemImage: "play.fill").font(.app(15, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
            .padding(.horizontal, 16).frame(minHeight: 44).background(.white, in: .capsule)
            .shadow(color: .danger.opacity(0.1), radius: 10, y: 4)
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
