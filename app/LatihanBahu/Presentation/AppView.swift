import SwiftUI

/// Setup, the three tabs, or the end of an erase.
struct AppView: View {
    private enum Stage: Equatable {
        case setup, main
        case wiped(sets: Int, references: Int)
    }

    let diary: TrainingDiary
    let refresh: () -> Void
    @State private var stage: Stage
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(diary: TrainingDiary, refresh: @escaping () -> Void) {
        self.diary = diary
        self.refresh = refresh
        _stage = State(initialValue: diary.plan == nil ? .setup : .main)
    }

    var body: some View {
        Group {
            switch stage {
            case .setup: SetupView(diary: diary, refresh: refresh) { stage = .main }
            case .main: MainView(diary: diary, refresh: refresh) { stage = .wiped(sets: $0, references: $1) }
            case .wiped(let sets, let references):
                WipedScreen(diary: diary, sets: sets, references: references) { stage = .setup }
            }
        }
        .font(.app(17))
        .tint(.ink)
        .preferredColorScheme(.light)
        .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: stage)
        .onChange(of: scenePhase) { if scenePhase == .active { refresh() } }
    }
}

enum Route: Hashable {
    case day(Date), set(UUID), visit, discussed(Int, lastVisit: Date?), guide(Movement)
    case references, reference(Movement), record(Movement), plan, edit(PlanItem, isNew: Bool), planUpdated(PlanChange)
    case data, sensor, about, connect, countFirst
}

private struct MainView: View {
    let diary: TrainingDiary
    let refresh: () -> Void
    let onWiped: (_ sets: Int, _ references: Int) -> Void
    @State private var tab = AppTab.today
    /// The exercise the user picked, on both screens. Nil follows the training.
    @State private var focus: Movement?

    var body: some View {
        // Our own bar sits in each root screen, so opened screens use the full height.
        TabView(selection: $tab) {
            ForEach(AppTab.allCases) { item in
                TabStack(tab: item, selection: $tab, focus: $focus, diary: diary, refresh: refresh, onWiped: onWiped)
                    .toolbar(.hidden, for: .tabBar)
                    .tag(item)
            }
        }
        .onChange(of: diary.sets.last?.id) { focus = nil }      // a new set is what the user is doing now
        .task { for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged).map({ _ in () }) { focus = nil } }
        .overlay(alignment: .top) { if let problem = diary.problem { ProblemBanner(text: problem) } }
    }
}

private struct ProblemBanner: View {
    let text: String

    var body: some View {
        RowText(title: "Belum tersimpan", detail: text)
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(.notice, in: .rect(cornerRadius: 24))
            .padding(.horizontal, 16)
    }
}

private struct TabStack: View {
    let tab: AppTab
    @Binding var selection: AppTab
    @Binding var focus: Movement?
    let diary: TrainingDiary
    let refresh: () -> Void
    let onWiped: (_ sets: Int, _ references: Int) -> Void
    @State private var path: [Route] = []
    /// Set again when the app opens, because it may have stayed in memory since yesterday.
    @State private var now = Date.now
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                switch tab {
                case .today: TodayScreen(diary: diary, now: now, focus: $focus) { selection = .history }
                case .history: HistoryScreen(diary: diary, now: now, focus: $focus)
                case .references: ReferenceListScreen(diary: diary)
                }
            }
            .safeAreaInset(edge: .bottom) { TabPill(tab: $selection) }
            .onChange(of: scenePhase) { if scenePhase == .active { now = .now } }
            .navigationDestination(for: Route.self) { route in
                RouteView(route: route, path: $path, diary: diary, refresh: refresh, onWiped: onWiped)
            }
        }
    }
}

struct RouteView: View {
    let route: Route
    @Binding var path: [Route]
    let diary: TrainingDiary
    let refresh: () -> Void
    let onWiped: (_ sets: Int, _ references: Int) -> Void

    var body: some View {
        switch route {
        case .day(let day): DayScreen(diary: diary, day: day)
        case .set(let id): SetScreen(diary: diary, id: id)
        case .visit: VisitScreen(diary: diary) { path = [.discussed($0, lastVisit: $1)] }
        case .discussed(let count, let lastVisit):
            DiscussedScreen(count: count) {
                diary.undoDiscussed(back: lastVisit)
                path = [.visit]
            } onDone: { path = [] }
        case .guide(let movement): GuideScreen(movement: movement)
        case .references: ReferenceListScreen(diary: diary, isRoot: false)
        case .reference(let movement): ReferenceScreen(diary: diary, movement: movement) { path.append(.record(movement)) }
        case .record(let movement): RecordOnWatchScreen(diary: diary, movement: movement)
        case .plan: PlanScreen(diary: diary)
        case .edit(let item, let isNew): EditPlanScreen(diary: diary, item: item, isNew: isNew) { path = [.plan, .planUpdated($0)] }
        case .planUpdated(let change): PlanUpdatedScreen(diary: diary, change: change) { path = [] }
        case .data: DataScreen(diary: diary, onWiped: onWiped)
        case .sensor: SensorScreen(status: diary.watch.sensor)
        case .about: AboutScreen()
        case .connect: ConnectScreen(diary: diary, checkAgain: refresh) { path = [] }
        case .countFirst: CountFirstScreen()
        }
    }
}
