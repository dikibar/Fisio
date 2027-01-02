import SwiftUI

/// How one exercise develops: its sets along the reference, or how far the arm came on the last days, and one day up close.
struct HistoryScreen: View {
    let diary: TrainingDiary
    var now = Date.now
    @Binding var focus: Movement?

    var body: some View {
        let all = diary.sets, movements = movements(all)
        RootPage {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 18) {
                    RootHeader(title: "Riwayat", action: ("Data", "Data latihan", .data))
                    if diary.isWatchAway, !all.isEmpty { AwayBanner(lastSync: diary.lastSync) }
                }
                .padding(.horizontal, 24)
                if let movement = movements.contains(where: { $0 == focus }) ? focus : all.last?.movement {
                    let sets = all.filter { $0.movement == movement }
                    if movements.count > 1 { MovementPicker(movements: movements, current: movement) { focus = $0 } }
                    Development(diary: diary, movement: movement, sets: sets, now: now).id(movement)
                    DayList(days: all.byDay()).padding(.horizontal, 24).padding(.top, 44)
                } else {
                    EmptyHistory().padding(.horizontal, 24)
                }
            }
            .padding(.bottom, 24)
        }
        .background(.white)
    }

    /// Everything that was ever trained, in a fixed order.
    private func movements(_ sets: [WorkoutSet]) -> [Movement] {
        let trained = Set(sets.map(\.movement))
        return Exercise.allCases.flatMap { exercise in Side.allCases.map { Movement(exercise: exercise, side: $0) } }.filter(trained.contains)
    }
}

private struct AwayBanner: View {
    let lastSync: Date?

    var body: some View {
        AdaptiveRow(alignment: .top, spacing: 14) {
            Image(systemName: "applewatch").font(.system(size: 18, weight: .semibold)).foregroundStyle(.ink)
                .frame(width: 44, height: 44).background(.white, in: .circle).accessibilityHidden(true)
            RowText(title: "Apple Watch belum terhubung", detail: "Dekatkan jam ke iPhone. Set baru akan masuk sendiri.\(synced)")
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(.notice, in: .rect(cornerRadius: 32))
        .accessibilityElement(children: .combine)
    }

    private var synced: String {
        guard let lastSync else { return "" }
        return " Terakhir sinkron \(Calendar.current.isDateInToday(lastSync) ? "" : "\(lastSync.shortDay), ")\(lastSync.clock)."
    }
}

private struct EmptyHistory: View {
    var body: some View {
        VStack(spacing: 0) {
            PlacedPicture(picture: .plainTorso, rect: CGRect(x: -103, y: 0, width: 600, height: 450))
                .frame(height: 380)
                .mask { LinearGradient(stops: [.init(color: .black, location: 0.6), .init(color: .clear, location: 0.95)], startPoint: .top, endPoint: .bottom) }
                .padding(.horizontal, -24)
            TitleBlock(title: "Set pertamamu akan muncul di sini",
                       detail: "Mulai latihan dari Apple Watch. Hasilnya terkirim ke iPhone setelah set selesai.")
        }
    }
}

private struct MovementPicker: View {
    let movements: [Movement]
    let current: Movement
    let pick: (Movement) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let hasLeft = movements.contains { $0.side == .left }
        ScrollViewReader { scroll in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(movements, id: \.self) { movement in
                        let isCurrent = movement == current
                        Button { pick(movement) } label: {
                            HStack(spacing: 10) {
                                ExerciseThumbnail(exercise: movement.exercise, side: movement.side, size: 44).clipShape(.circle).accessibilityHidden(true)
                                Text(hasLeft ? "\(movement.exercise.title), \(movement.side.lower)" : movement.exercise.title)
                                    .font(.app(16, .semibold)).foregroundStyle(isCurrent ? .white : .ink)
                            }
                            .padding(.leading, 6).padding(.trailing, 18).padding(.vertical, 6)
                            .background(isCurrent ? .ink : .quiet, in: .capsule)
                            .contentShape(.capsule)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(movement.title)
                        .accessibilityAddTraits(isCurrent ? .isSelected : [])
                    }
                }
            }
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .scrollIndicators(.hidden)
            .onAppear { show(scroll) }
            .onChange(of: current) { withAnimation(reduceMotion ? nil : .default) { show(scroll) } }
        }
        .padding(.top, 20)
    }

    /// The first two fit next to each other, so the row only moves for the ones after them.
    private func show(_ scroll: ScrollViewProxy) {
        let isNearStart = movements.prefix(textSize.isAccessibilitySize ? 1 : 2).contains(current)
        scroll.scrollTo(isNearStart ? movements[0] : current, anchor: isNearStart ? .leading : .center)
    }
}

private struct Development: View {
    let diary: TrainingDiary
    let movement: Movement
    let sets: [WorkoutSet]
    let now: Date
    @State private var picked: Date?

    var body: some View {
        let days = sets.byDay().reversed().map { (day: $0.day, sets: $0.movements.flatMap(\.sets)) }
        let month = Stretch(sets: sets.lastDays(28, until: now)), selected = days.first { $0.day == picked } ?? days[days.count - 1]
        let target = diary.targetAngle(for: movement)
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if let latest = days.last(where: { Stretch(sets: $0.sets).meanAngle != nil }), let mean = Stretch(sets: latest.sets).meanAngle {
                    TitleBlock(title: "\(movement.exercise.placeText(mean)) dari target \(movement.exercise.placeText(target))",
                               detail: "\(movement.exercise.title), rata-rata \(Calendar.current.isDateInToday(latest.day) ? "hari ini" : latest.day.dayMonth)")
                } else if month.compared > 0 {
                    TitleBlock(title: "\(month.similar) dari \(month.compared) set mirip acuan", detail: "28 hari terakhir")
                } else if diary.reference(for: movement) == nil, diary.plan?.trains(movement) == true {
                    VStack(alignment: .leading, spacing: 16) {
                        TitleBlock(title: "Belum ada acuan", detail: "Rekam satu set contoh bersama fisioterapis. Setelah itu kelurusan gerakmu muncul di sini.")
                        NavigationLink("Rekam acuan di jam", value: Route.record(movement)).buttonStyle(.pill(.dark))
                    }
                } else {
                    TitleBlock(title: "\(month.sets.count) set tercatat", detail: "28 hari terakhir, belum ada yang dibandingkan")
                }
            }
            .padding(.horizontal, 24).padding(.top, 30)
            if sets.contains(where: { $0.meanAngle != nil }) {
                AngleFan(movement: movement, target: target, days: days.compactMap { day in Stretch(sets: day.sets).meanAngle.map { (day.day, $0) } }.suffix(4))
                Text("Perkiraan dari sensor jam.").font(.app(15, relativeTo: .subheadline)).foregroundStyle(.inkSoft).padding(.horizontal, 24).padding(.top, 10)
            } else if sets.contains(where: { $0.deviation != nil }) {
                // shortcut: 30 days keep the drawing below the largest texture; load in parts when people want to look further back
                ThreadChart(days: days.suffix(30), selected: selected.day) { picked = $0 }.padding(.top, 22)
                Text("Garis tengah adalah acuanmu. Makin lurus pitanya, makin dekat gerakmu. Di luar jalur berarti berbeda."
                     + (Set(sets.filter { $0.deviation != nil }.map(\.referenceID)).count > 1 ? " Garis putus menandai acuan yang diganti." : ""))
                    .font(.app(15, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                    .padding(.horizontal, 24).padding(.top, 14)
            }
            OneDay(day: selected.day, sets: selected.sets).padding(.horizontal, 24).padding(.top, 34)
        }
    }
}

/// The last days as positions of the arm, the newest strongest.
private struct AngleFan: View {
    let movement: Movement
    let target: Double
    let days: [(day: Date, angle: Double)]
    private static let fills: [Color] = [.action, .action.opacity(0.65), .action.opacity(0.35), .action.opacity(0.18)]
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let exercise = movement.exercise, start = exercise.guide.measuredStart, isRight = movement.side == .right
        let newestFirst = Array(days.reversed().enumerated())
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                // The widest lies lowest, so that every day keeps an edge.
                ForEach(newestFirst.sorted { $0.element.angle > $1.element.angle }, id: \.element.day) { age, day in
                    ArmWedge(movement: movement, from: start, to: day.angle, radius: 0.62, square: exercise.phoneSquare).fill(.white)
                    ArmWedge(movement: movement, from: start, to: day.angle, radius: 0.62, square: exercise.phoneSquare).fill(Self.fills[age])
                }
                AngleScene(movement: movement, still: days.last?.angle, square: exercise.phoneSquare)
                TargetLine(movement: movement, target: target, square: exercise.phoneSquare)
            }
            .containerRelativeFrame(.vertical) { height, _ in min(330, height * 0.4) }
            .overlay(alignment: isRight ? .bottomTrailing : .bottomLeading) {
                if !textSize.isAccessibilitySize { list(newestFirst).padding(.horizontal, 24) }
            }
            if textSize.isAccessibilitySize { list(newestFirst).padding(.horizontal, 24) }
        }
        .padding(.top, 8)
    }

    private func list(_ days: [(offset: Int, element: (day: Date, angle: Double))]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(days, id: \.element.day) { age, day in
                HStack(spacing: 8) {
                    Circle().fill(Self.fills[age]).frame(width: 12, height: 12)
                    Text(movement.exercise.angleText(day.angle)).font(.app(18, .semibold)).foregroundStyle(.ink)
                    Text(day.day.shortDay).font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(day.day.dayTitle), rata-rata \(movement.exercise.placeText(day.angle))")
            }
        }
        .shadow(color: .white, radius: 3).shadow(color: .white, radius: 6)
    }
}

/// The thread of all days, newest at the right. A day is one tap area.
private struct ThreadChart: View {
    let days: [(day: Date, sets: [WorkoutSet])]
    let selected: Date
    let pick: (Date) -> Void
    private let height: CGFloat = 232
    @State private var width: CGFloat = 393

    var body: some View {
        let columns = columns
        ScrollView(.horizontal) {
            ZStack(alignment: .topLeading) {
                ReferenceThread(stops: stops(columns), highlighted: Set(days.first { $0.day == selected }?.sets.map(\.id) ?? [])).frame(height: height)
                HStack(spacing: 0) {
                    ForEach(Array(days.enumerated()), id: \.element.day) { i, day in
                        let isSelected = day.day == selected
                        Button { pick(day.day) } label: {
                            VStack(spacing: 10) {
                                Color.clear.frame(height: height)
                                Text(day.day.shortDay).font(.app(13, .semibold, relativeTo: .caption)).foregroundStyle(isSelected ? .white : .ink)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                    .padding(.horizontal, 6).frame(minWidth: 52, minHeight: 30)
                                    .background(isSelected ? .ink : .clear, in: .capsule)
                            }
                            .frame(width: columns[i])
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(day.day.dayTitle), \(day.sets.summary)")
                        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                    }
                }
            }
            .frame(width: max(width, columns.reduce(0, +)), alignment: .leading)
        }
        .defaultScrollAnchor(.trailing)
        .scrollIndicators(.hidden)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .overlay(alignment: .topLeading) {
            // Each word touches the edge of the lane it is about.
            VStack(alignment: .leading, spacing: height * ReferenceThread.lane * 2 + 8) {
                Text("Di luar jalur: berbeda")
                Text("Di luar jalur: berbeda")
            }
            .foregroundStyle(.inkSoft)
            .font(.app(13, .semibold, relativeTo: .caption))
            .padding(.leading, 24)
            .frame(height: height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)      // part of the picture
    }

    private var columns: [CGFloat] {
        let least = days.map { max(72, CGFloat($0.sets.count) * 24 + 8) }, sum = least.reduce(0, +)
        return sum < width ? least.map { $0 * width / sum } : least      // few days fill the screen
    }

    private func stops(_ columns: [CGFloat]) -> [ReferenceThread.Stop] {
        var left: CGFloat = 0
        return zip(days, columns).flatMap { day, column in
            defer { left += column }
            return ReferenceThread.evenly(day.sets, width: column).map { ReferenceThread.Stop(set: $0.set, x: left + $0.x) }
        }
    }
}

private struct OneDay: View {
    let day: Date
    let sets: [WorkoutSet]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionTitle(day.dayTitle, detail: sets.summary).padding(.bottom, 8)
            ForEach(Array(sets.enumerated()), id: \.element.id) { i, set in
                NavigationLink(value: Route.set(set.id)) {
                    HStack(spacing: 14) {
                        OutcomeBadge(outcome: set.outcome, size: 36)
                        if let reached = set.reachedReps, let angles = set.angles, let target = set.targetAngle, let mean = set.meanAngle {
                            RowText(title: "Set \(i + 1)", detail: "\(reached) dari \(angles.count) sampai \(set.movement.exercise.placeText(target))" + (set.corrected.map { ", dikoreksi jadi \($0)" } ?? ""))
                            Spacer(minLength: 0)
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(set.movement.exercise.angleText(mean)).font(.app(26, .semibold, relativeTo: .title2)).foregroundStyle(.ink)
                                if let side = set.movement.exercise.angleSide(mean) { Text(side).font(.app(13, relativeTo: .caption)).foregroundStyle(.inkSoft) }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(set.meanText ?? "")
                        } else {
                            RowText(title: "Set \(i + 1), \(set.repsText)", detail: "\(set.resultTitle), \(set.end.timeIntervalSince(set.start).lengthText)")
                            Spacer(minLength: 0)
                            Ribbon(heights: set.heights, showsBase: false).frame(width: 84, height: 26)
                        }
                        Chevron()
                    }
                    .padding(.vertical, 8)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityValue(set.straightnessText ?? "")
                .accessibilityAddTraits(.isButton)
            }
        }
        .animation(nil, value: day)
    }
}

/// Every day with all its exercises.
private struct DayList: View {
    let days: [(day: Date, movements: [DaySets])]

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 4) {
            SectionTitle("Semua hari latihan").padding(.bottom, 10)
            ForEach(days, id: \.day) { day, movements in
                let sets = movements.flatMap(\.sets)
                NavigationLink(value: Route.day(day)) {
                    HStack(spacing: 14) {
                        RowText(title: day.dayTitle, detail: "\(Set(movements.map(\.movement.exercise)).count) latihan, \(sets.summary)")
                        Spacer(minLength: 0)
                        Chevron()
                    }
                    .padding(.vertical, 12)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
            }
        }
    }
}
