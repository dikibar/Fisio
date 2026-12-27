import SwiftUI

struct HistoryScreen: View {
    let diary: TrainingDiary
    var now = Date.now

    var body: some View {
        let days = diary.sets.byDay()
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Header()
                if diary.isWatchAway, !days.isEmpty { AwayBanner(lastSync: diary.lastSync) }
                if days.isEmpty {
                    EmptyHistory()
                } else {
                    WeekCard(week: diary.sets.week(of: now))
                    ForEach(days, id: \.day) { day, movements in
                        Text(day.dayTitle).font(.app(17, .semibold)).foregroundStyle(.inkSoft).padding(.top, 14)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(movements) { sets in
                            NavigationLink(value: Route.day(day)) { DayCard(sets: sets) }.buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 12)
        }
        .background(.backdrop)
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct Header: View {
    var body: some View {
        HStack {
            TitleBlock(title: "Riwayat")
            NavigationLink(value: Route.data) {
                Image(systemName: "slider.horizontal.3").font(.system(size: 18, weight: .semibold)).foregroundStyle(.ink)
                    .frame(width: 48, height: 48).background(.white, in: .circle)
                    .shadow(color: .danger.opacity(0.1), radius: 10, y: 4)
            }
            .accessibilityLabel("Data latihan")
        }
        .padding(.top, 12)
    }
}

private struct AwayBanner: View {
    let lastSync: Date?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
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

/// One block per set.
private struct WeekCard: View {
    let week: [(day: Date, count: Int)]

    var body: some View {
        let total = week.reduce(0) { $0 + $1.count }, most = max(6, week.map(\.count).max() ?? 0)
        AdaptiveRow(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                NumberText(value: total, size: 52)
                Text("set minggu ini").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft).modifier(BesidePicture(width: 74))
            }
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(week, id: \.day) { day, count in
                    VStack(spacing: 7) {
                        VStack(spacing: 3) {
                            ForEach(0..<count, id: \.self) { _ in Capsule().fill(.action).frame(height: max(3, 74 / CGFloat(most) - 3)) }
                            if count == 0 { Capsule().fill(.ink.opacity(0.12)).frame(height: 3) }
                        }
                        Text(day.weekday).font(.app(12, relativeTo: .caption)).foregroundStyle(.ink).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .padding(20)
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(total) set minggu ini. " + week.filter { $0.count > 0 }.map { "\($0.day.dayTitle), \($0.count) set" }.joined(separator: ". "))
    }
}

private struct DayCard: View {
    let sets: DaySets

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            ExerciseTile(movement: sets.movement)
            VStack(alignment: .leading, spacing: 12) {
                Text(sets.movement.side == .right ? sets.movement.exercise.title : sets.movement.title).font(.app(17, .semibold)).foregroundStyle(.ink)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), alignment: .leading, spacing: 10) {
                    ForEach(sets.sets) { set in
                        VStack(alignment: .leading, spacing: 10) {
                            Ribbon(heights: set.heights, showsBase: false).frame(height: 17)
                            if set.outcome == .similar || set.outcome == .different {
                                OutcomeBadge(outcome: set.outcome, size: 24)
                            } else {
                                Text(set.reps, format: .number).font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                                    .frame(height: 24).accessibilityLabel("\(set.reps) repetisi")
                            }
                        }
                    }
                }
            }
            .padding(.top, 6)
        }
        .padding(12)
        .card()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

struct DayScreen: View {
    let diary: TrainingDiary
    let day: Date

    var body: some View {
        let sets = diary.sets.on(day), different = sets.count { $0.outcome == .different }
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TitleBlock(title: day.dayTitle, detail: "\(sets.count) set" + (different > 0 ? ", \(different) berbeda dari acuan" : "")).padding(.bottom, 8)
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
        .barTitle("Riwayat")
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
