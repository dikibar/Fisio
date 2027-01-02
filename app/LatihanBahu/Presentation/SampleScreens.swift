#if DEBUG && targetEnvironment(simulator)
import SwiftUI

/// Any screen with made-up content, to check the layout. Launch with `-sampel day`.
@MainActor
enum SampleScreens {
    static let requested = UserDefaults.standard.string(forKey: "sampel").map(view)

    private static func view(_ name: String) -> AnyView {
        let diary = TrainingDiary(storage: JSONFiles(directory: .temporaryDirectory.appending(path: UUID().uuidString)))
        let raise = Movement(exercise: .forwardElevation, side: .right), rotation = Movement(exercise: .externalRotation, side: .right)
        let row = Movement(exercise: .trapeziusRow, side: .right)
        let calendar = Calendar.current, morning = calendar.date(bySettingHour: 0, minute: 10, second: 0, of: .now)!
        let isEmpty = ["emptyToday", "emptyHistory", "emptyReferences", "connect", "notPaired", "appMissing"].contains(name)
        diary.presence = name == "notPaired" ? .notPaired : name == "appMissing" ? .appMissing : .ready

        if name == "welcome" { return AnyView(AppView(diary: diary, refresh: {})) }
        diary.save([PlanItem(.forwardElevation, right: 12, left: name == "twoArms" ? 10 : nil), PlanItem(.externalRotation), PlanItem(.trapeziusRow)])
        let old = ReferenceSummary(movement: raise, recorded: morning - 6 * 86_400, swings: [1, 0.96, 1, 0.97, 1, 0.95, 1, 0.98, 0.97, 1])
        let second = ReferenceSummary(movement: rotation, recorded: morning - 6 * 86_400, swings: [1, 0.96, 1, 0.97, 1, 0.95, 1, 0.98])
        diary.apply(WatchState(references: isEmpty ? [] : [old, second], sensor: name == "denied" ? .denied : name == "connect" ? .unknown : .working,
                               planUpdated: name == "away" ? nil : diary.plan?.updated))

        @discardableResult
        func add(_ movement: Movement, daysAgo: Double, minute: Double, _ outcome: WorkoutSet.Outcome = .similar, distance: Double? = nil,
                 reference: UUID? = nil, seconds: Double = 48) -> UUID {
            let heights = [1, 0.97, 1, 0.98, 1, 0.95, 1, 0.98, 0.97] + (outcome == .different ? [0.7, 0.62, 0.52] : [1, 0.98, 0.99])
            let start = morning - daysAgo * 86_400 + minute * 60
            let full = movement.exercise.guide.measuredEnd, far = 1.1 - (distance ?? 0.9) * 0.1
            let set = WorkoutSet(movement: movement, start: start, end: start + seconds, target: 12, counted: 12, swings: heights,
                                 referenceSwing: 1, referenceID: reference ?? old.id, outcome: outcome,
                                 distance: outcome == .similar ? distance ?? 0.9 : outcome == .different ? distance ?? 2.9 : nil,
                                 angles: outcome == .noReference ? nil : outcome == .different && distance == nil
                                     ? [1, 1.01, 1, 1, 0.94, 0.93, 0.89, 0.84, 0.8, 0.76, 0.7, 0.64].map { $0 * full } : heights.map { $0 * far * full },
                                 targetAngle: full)
            diary.handle(.finished(set))
            return set.id
        }
        var similar = UUID(), different = UUID(), counted = UUID()
        if !isEmpty, !["visit", "nothing", "discussed"].contains(name) {
            // Three weeks that come closer to the reference. The first days belong to an older one.
            let past: [(Double, [Double])] = [(19, [3.4, 2.2, 1.9]), (17, [2.6, 1.6]), (15, [1.7, 2.1, 1.5]), (12, [1.6, 1.3, 1.9]), (10, [1.4, 1.5]),
                                              (8, [1.2, 1.8, 1.3]), (5, [1.1, 1.3, 1]), (3, [1.2, 0.9, 1.1]), (1, [0.8, 1.1])]
            for (day, distances) in past {
                for (i, distance) in distances.enumerated() {
                    add(raise, daysAgo: day, minute: Double(i) * 2 + 10, distance > Method.limit ? .different : .similar, distance: distance,
                        reference: day > 13 ? second.id : nil, seconds: 54 - day / 2 + Double(i))
                    if day < 13 { add(rotation, daysAgo: day, minute: Double(i) * 2 + 20, distance: max(0.8, distance - 0.4), seconds: 44 + Double(i)) }
                }
            }
        }
        if !isEmpty {
            counted = add(row, daysAgo: 2, minute: 0, .noReference)
            add(row, daysAgo: 2, minute: 2, .noReference)
            add(rotation, daysAgo: 1, minute: 0)
            similar = add(raise, daysAgo: 0, minute: 0)
            if name != "nothing" { different = add(raise, daysAgo: 0, minute: 2, .different) }
            add(raise, daysAgo: 0, minute: 4)
            add(rotation, daysAgo: 0, minute: 6)
        }
        if name == "away" { diary.hasUndelivered = true }

        let route: Route? = switch name {
        case "day": .day(calendar.startOfDay(for: .now))
        case "similar": .set(similar)
        case "different": .set(different)
        case "counted": .set(counted)
        case "visit", "nothing": .visit
        case "discussed": .discussed(2, lastVisit: nil)
        case "reference": .reference(raise)
        case "referenceRow": .reference(rotation)
        case "record": .record(raise)
        case "plan": .plan
        case "edit", "twoArms": .edit(diary.plan!.items[0], isNew: false)
        case "planUpdated": .planUpdated(PlanChange(from: PlanItem(.forwardElevation, right: 10), to: diary.plan!.items[0])!)
        case "data": .data
        case "denied": .sensor
        case "about": .about
        case "guide": .guide(raise)
        case "guideRotation": .guide(rotation)
        case "guideRow": .guide(row)
        case "guideLeft": .guide(Movement(exercise: .externalRotation, side: .left))
        case "connect", "notPaired", "appMissing": .connect
        case "countFirst": .countFirst
        default: nil
        }
        if let route { return AnyView(Opened(diary: diary, path: [route])) }
        switch name {
        case "history", "away", "emptyHistory": return AnyView(Root(tab: .history) { HistoryScreen(diary: diary, focus: $0) })
        case "references", "emptyReferences": return AnyView(Root(tab: .references) { _ in ReferenceListScreen(diary: diary) })
        case "wiped", "waiting":
            diary.wipe()
            if name == "wiped" { diary.apply(WatchState(wipedAt: .distantFuture)) }
            return AnyView(WipedScreen(diary: diary, sets: 22, references: 2) {}.font(.app(17)))
        case "stopped":
            diary.save([])
            return AnyView(AppView(diary: diary, refresh: {}))
        case "left":      // both arms, and more days than the drawing holds
            diary.save([PlanItem(.forwardElevation, right: 12, left: 10)])
            let left = Movement(exercise: .forwardElevation, side: .left)
            for day in 1...50 {
                for i in 0..<5 { add(left, daysAgo: Double(day), minute: Double(i) * 2 + 30, distance: 0.7 + Double((day * 7 + i * 3) % 10) / 10) }
            }
            return AnyView(AppView(diary: diary, refresh: {}))
        case "done":
            for movement in [raise, rotation, rotation, row, row, row] { add(movement, daysAgo: 0, minute: 8) }
            return AnyView(AppView(diary: diary, refresh: {}))
        case "today", "emptyToday": return AnyView(AppView(diary: diary, refresh: {}))
        default: fatalError("There is no sample screen called \(name)")      // a test must not check another screen unnoticed
        }
    }

    private struct Opened: View {
        let diary: TrainingDiary
        @State var path: [Route]

        var body: some View {
            NavigationStack(path: $path) {
                Color.clear.navigationDestination(for: Route.self) {
                    RouteView(route: $0, path: $path, diary: diary, refresh: {}) { _, _ in }
                }
            }
            .font(.app(17)).tint(.ink)
        }
    }

    private struct Root<Content: View>: View {
        @State var tab: AppTab
        @State private var focus: Movement?
        @ViewBuilder let content: (Binding<Movement?>) -> Content

        init(tab: AppTab, @ViewBuilder content: @escaping (Binding<Movement?>) -> Content) {
            _tab = State(initialValue: tab)
            self.content = content
        }

        var body: some View {
            NavigationStack { content($focus).safeAreaInset(edge: .bottom) { TabPill(tab: $tab) } }.font(.app(17)).tint(.ink)
        }
    }
}
#endif
