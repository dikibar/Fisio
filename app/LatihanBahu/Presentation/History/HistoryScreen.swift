import SwiftUI

/// How one exercise develops: its sets along the reference, one day up close, and this week next to the week before.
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
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if month.compared > 0 {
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
            if sets.contains(where: { $0.deviation != nil }) {
                // shortcut: 30 days keep the drawing below the largest texture; load in parts when people want to look further back
                ThreadChart(days: days.suffix(30), selected: selected.day) { picked = $0 }.padding(.top, 22)
                Text("Garis tengah adalah acuanmu. Makin lurus pitanya, makin dekat gerakmu. Di luar jalur berarti berbeda."
                     + (Set(sets.filter { $0.deviation != nil }.map(\.referenceID)).count > 1 ? " Garis putus menandai acuan yang diganti." : ""))
                    .font(.app(15, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                    .padding(.horizontal, 24).padding(.top, 14)
            }
            OneDay(day: selected.day, sets: selected.sets).padding(.horizontal, 24).padding(.top, 34)
            WeekComparison(now: Stretch(sets: sets.lastDays(7, until: now)), before: Stretch(sets: sets.lastDays(7, until: now, skipping: 7)),
                           target: diary.plan?.items.first { $0.exercise == movement.exercise }?[movement.side])
                .padding(.horizontal, 24).padding(.top, 44)
        }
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
                        RowText(title: "Set \(i + 1), \(set.repsText)", detail: "\(set.resultTitle), \(set.end.timeIntervalSince(set.start).lengthText)")
                        Spacer(minLength: 0)
                        Ribbon(heights: set.heights, showsBase: false).frame(width: 84, height: 26)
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

/// The last seven days above the seven before. Only what was measured, without calling it better or worse.
private struct WeekComparison: View {
    let now: Stretch
    let before: Stretch
    let target: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            SectionTitle("7 hari terakhir", detail: "Pita muda: 7 hari sebelumnya")
            if now.compared + before.compared > 0 {
                Measure(title: "Mirip acuan", now: similar(now), before: similar(before), full: 1)
            }
            Measure(title: "Hari latihan", now: days(now), before: days(before), full: 7)
            Measure(title: "Repetisi per set" + (target.map { ", target \($0)" } ?? ""), now: reps(now), before: reps(before), full: target.map(Double.init) ?? 1)
            if now.usualSeconds ?? before.usualSeconds != nil {
                Measure(title: "Lama per set", now: length(now), before: length(before), full: 1)
            }
        }
    }

    private func similar(_ part: Stretch) -> Measure.Value? {
        part.compared == 0 ? nil : .init(size: Double(part.similar) / Double(part.compared), text: "\(part.similar) dari \(part.compared) set")
    }

    private func days(_ part: Stretch) -> Measure.Value? { part.days == 0 ? nil : .init(size: Double(part.days), text: "\(part.days) hari") }

    private func reps(_ part: Stretch) -> Measure.Value? {
        part.usualReps.map { .init(size: $0, text: $0.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "id_ID")))) }
    }

    private func length(_ part: Stretch) -> Measure.Value? { part.usualSeconds.map { .init(size: $0, text: $0.lengthText) } }
}

/// Two leaning bands: now strong, before pale.
private struct Measure: View {
    struct Value {
        let size: Double
        let text: String
    }

    let title: String
    let now: Value?
    let before: Value?
    /// The size of a full band, unless one of the two is larger.
    let full: Double

    var body: some View {
        let most = max(full, now?.size ?? 0, before?.size ?? 0)
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.app(17, .semibold)).foregroundStyle(.ink)
            line(now, name: "Sekarang", most: most, height: 30, fill: .action, text: .ink)
            line(before, name: "Sebelumnya", most: most, height: 14, fill: .glow, text: .inkSoft)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). Sekarang \(now?.text ?? "belum ada"), sebelumnya \(before?.text ?? "belum ada")")
    }

    private func line(_ value: Value?, name: String, most: Double, height: CGFloat, fill: Color, text: Color) -> some View {
        AdaptiveRow(spacing: 14) {
            GeometryReader { space in
                ZStack(alignment: .leading) {
                    Band().fill(.quiet)
                    if let value, value.size > 0 { Band().fill(fill).frame(width: max(height, space.size.width * value.size / most)) }
                }
            }
            .frame(height: height)
            Text(value?.text ?? "Belum ada").font(.app(fill == .action ? 17 : 14, .semibold, relativeTo: .subheadline)).foregroundStyle(text)
                .frame(minWidth: 104, alignment: .leading)
        }
    }

    private struct Band: Shape {
        func path(in rect: CGRect) -> Path {
            let lean = rect.height * 0.45
            return Path {
                $0.addLines([CGPoint(x: lean, y: 0), CGPoint(x: rect.maxX, y: 0), CGPoint(x: rect.maxX - lean, y: rect.maxY), CGPoint(x: 0, y: rect.maxY)])
                $0.closeSubpath()
            }
        }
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
