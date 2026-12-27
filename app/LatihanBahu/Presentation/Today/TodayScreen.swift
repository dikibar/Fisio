import SwiftUI

struct TodayScreen: View {
    let diary: TrainingDiary
    var now = Date.now

    var body: some View {
        let today = diary.sets.on(now), items = diary.plan?.items ?? []
        // The latest exercise fills the screen; before the first set that is the first one of the plan.
        let main = today.last.flatMap { set in items.first { $0.exercise == set.movement.exercise } } ?? items.first
        ScrollView {
            VStack(spacing: 14) {
                if let main {
                    let sets = today.filter { main.movements.contains($0.movement) }
                    MainExercise(item: main, sets: sets, all: today, day: now)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
                        ForEach(items.filter { $0.exercise != main.exercise }) { item in
                            OtherExercise(item: item, progress: item.progress(today), day: now)
                        }
                    }
                } else {
                    NoPlan()
                }
                NextStep(diary: diary, hasTrained: !today.isEmpty)
            }
            .padding(.horizontal, 24).padding(.bottom, 12)
        }
        .background {
            ZStack(alignment: .top) {
                Color.backdrop
                Glow(center: UnitPoint(x: 0.6, y: 0.18))
            }
            .ignoresSafeArea()
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct MainExercise: View {
    let item: PlanItem
    let sets: [WorkoutSet]
    let all: [WorkoutSet]
    let day: Date

    var body: some View {
        let side = sets.last?.movement.side ?? item.movements.first?.side ?? .right
        VStack(alignment: .leading, spacing: 0) {
            Text(day.dayTitle).font(.app(17, .semibold)).foregroundStyle(.ink)
            Text(item.exercise.title).font(.app(46, .semibold, relativeTo: .largeTitle)).tracking(-1).lineSpacing(-4)
                .foregroundStyle(.ink).modifier(BesidePicture(width: 210)).fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)
            Text(sets.isEmpty ? "Belum dimulai" : "\(sets.count) dari \(item.progress(sets).total) set selesai").foregroundStyle(.ink).padding(.top, 8)
            chip.padding(.top, 14)
            NavigationLink(value: Route.day(Calendar.current.startOfDay(for: day))) {
                SetSummaryCard(item: item, sets: sets, all: all)
            }
            .buttonStyle(.plain)
            .allowsHitTesting(!sets.isEmpty)
            .padding(.top, 30)
        }
        .padding(.top, 16)
        .background(alignment: .top) {
            PlacedPicture(picture: .exercise(item.exercise), side: side, rect: rect(side))
                .frame(height: 625)
                .mask { LinearGradient(stops: [.init(color: .black, location: 0.7), .init(color: .clear, location: 0.88)], startPoint: .top, endPoint: .bottom) }
                .padding(.horizontal, -24)
                .offset(y: -90)      // starts behind the status bar
        }
    }

    @ViewBuilder private var chip: some View {
        let different = sets.filter { $0.outcome == .different }
        if let first = different.first {
            OutcomeChip(outcome: .different, text: different.count == 1 ? "Set \(all.number(of: first)) berbeda" : "\(different.count) set berbeda")
        } else {
            Text(item.exercise.muscle).font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.white)
                .padding(.horizontal, 13).padding(.vertical, 8).background(.ink, in: .capsule)
        }
    }

    private func rect(_ side: Side) -> CGRect {
        let isRight = side == .right
        return switch item.exercise {
        case .forwardElevation: CGRect(x: isRight ? 90 : -90, y: 60, width: 500, height: 545)
        case .externalRotation: CGRect(x: isRight ? 0 : -190, y: 30, width: 500, height: 545)
        case .trapeziusRow: CGRect(x: isRight ? 10 : -170, y: 0, width: 500, height: 545)
        }
    }
}

/// One line per set, planned ones pale.
private struct SetSummaryCard: View {
    let item: PlanItem
    let sets: [WorkoutSet]
    let all: [WorkoutSet]

    private struct Line: Identifiable {
        let id: String
        let title: String
        let set: WorkoutSet?
        let target: Int
    }

    private var lines: [Line] {
        item.movements.flatMap { movement in
            let done = sets.filter { $0.movement == movement }
            return (0..<max(item.sets, done.count)).map { i in
                let title = item.movements.count == 1 ? "Set \(i + 1)" : "\(movement.side.title) \(i + 1)"
                return Line(id: title, title: title, set: i < done.count ? done[i] : nil, target: item[movement.side] ?? 12)
            }
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(lines) { line in
                SetLine(title: line.title, set: line.set, target: line.target)
            }
        }
        .padding(18)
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

private struct OtherExercise: View {
    let item: PlanItem
    let progress: (done: Int, total: Int)
    let day: Date

    var body: some View {
        NavigationLink(value: progress.done > 0 ? Route.day(Calendar.current.startOfDay(for: day)) : .plan) {
            VStack(alignment: .leading, spacing: 3) {
                Spacer(minLength: 100)
                Text(item.exercise.shortTitle).font(.app(17, .semibold)).foregroundStyle(.ink)
                Text("\(progress.done) dari \(progress.total) set").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                HStack(spacing: 4) {
                    ForEach(0..<progress.total, id: \.self) { i in
                        Capsule().fill(i < progress.done ? .action : Color.ink.opacity(0.12)).frame(height: 7)
                    }
                }
                .padding(.top, 8)
                .accessibilityHidden(true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(alignment: .top) {
                let side = item.movements.first?.side ?? .right
                PlacedPicture(picture: .exercise(item.exercise), side: side, rect: rect(side), canvas: 166)
                    .mask { LinearGradient(stops: [.init(color: .black, location: 0.4), .init(color: .clear, location: 0.58)], startPoint: .top, endPoint: .bottom) }
            }
            .clipShape(.rect(cornerRadius: 32))
            .contentShape([.interaction, .accessibility], .rect(cornerRadius: 32))      // pictures reach outside the card
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func rect(_ side: Side) -> CGRect {
        let isRight = side == .right
        return switch item.exercise {
        case .forwardElevation: CGRect(x: isRight ? 0 : -10, y: -50, width: 232, height: 253)
        case .externalRotation: CGRect(x: isRight ? -62 : -72, y: -35, width: 250, height: 273)
        case .trapeziusRow: CGRect(x: isRight ? -50 : -40, y: -45, width: 232, height: 253)
        }
    }
}

private struct NextStep: View {
    let diary: TrainingDiary
    let hasTrained: Bool

    var body: some View {
        let toDiscuss = diary.setsToDiscuss.count
        if toDiscuss > 0 {
            NavigationLink(value: Route.visit) {
                DarkBar(title: "\(toDiscuss) set untuk fisioterapis", detail: "Berbeda dari acuan", symbol: "arrow.right")
            }
            .buttonStyle(.plain)
        } else if !hasTrained, diary.plan?.items.isEmpty == false {
            NavigationLink(value: Route.connect) {
                DarkBar(title: "Mulai dari Apple Watch", detail: diary.isPlanOnWatch ? "Rencana sudah ada di jam" : "Rencana belum sampai di jam",
                        symbol: "applewatch")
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
