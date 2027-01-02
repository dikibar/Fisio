import SwiftUI

/// Shows the screen that `WorkoutFlow` asks for.
struct WorkoutView: View {
    let flow: WorkoutFlow
    let checkForPlan: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            CurrentScreen(flow: flow, checkForPlan: checkForPlan)
        }
        .tint(.action)
        .preferredColorScheme(.light)
        .onChange(of: flow.book.plan) { flow.planChanged() }
        .onChange(of: scenePhase) { if scenePhase == .active { flow.becameActive() } }
        .onChange(of: flow.book.sets) { flow.setsChanged() }
        .onChange(of: flow.book.request) { flow.requestChanged() }
    }
}

private struct CurrentScreen: View {
    let flow: WorkoutFlow
    let checkForPlan: () -> Void

    var body: some View {
        switch flow.screen {
        case .waitingForPlan: WaitingForPlanScreen(checkAgain: checkForPlan)
        case .wearWatch(let side): WearWatchScreen(side: side) { flow.watchIsOn(side) }
        case .sensorIntro: SensorIntroScreen(next: flow.acceptSensor)
        case .sensorDenied: SensorDeniedScreen(close: flow.goHome, retry: flow.retrySensor)
        case .sensorMissing: SensorMissingScreen(close: flow.goHome)
        case .ready: ReadyScreen(flow: flow)
        case .today: TodayScreen(flow: flow)
        case .invite(let movement): InviteScreen(flow: flow, movement: movement)
        case .prepare(let assignment): PrepareScreen(flow: flow, assignment: assignment)
        case .countdown: CountdownScreen(left: flow.countdown, ready: (flow.job?.movement.exercise ?? .forwardElevation).guide.ready)
        case .counting: CountingScreen(flow: flow)
        case .confirmEnd: ConfirmEndScreen(flow: flow)
        case .interrupted: InterruptedScreen(flow: flow)
        case .unread: UnreadScreen(flow: flow)
        case .comparing: ComparingScreen(flow: flow)
        case .whichExercise(let chosen, let read): WhichExerciseScreen(flow: flow, chosen: chosen, read: read)
        case .exerciseSwitched(let old, let id):
            if let set = flow.book.set(id) { ExerciseSwitchedScreen(flow: flow, old: old, set: set) }
        case .result(let id): if let set = flow.book.set(id) { ResultScreen(flow: flow, set: set) }
        case .correct(let id): if let set = flow.book.set(id) { CorrectScreen(flow: flow, set: set) }
        case .confirmDelete(let id): if let set = flow.book.set(id) { ConfirmDeleteScreen(flow: flow, set: set) }
        case .exerciseDone(let exercise): ExerciseDoneScreen(flow: flow, exercise: exercise)
        case .allDone: AllDoneScreen(flow: flow)
        case .recording: RecordingScreen(flow: flow)
        case .confirmStopRecording: ConfirmStopRecordingScreen(flow: flow)
        case .recordingBroken: RecordingBrokenScreen(flow: flow)
        case .recordingShort: RecordingShortScreen(flow: flow)
        case .review: ReviewScreen(flow: flow)
        case .confirmDiscard: ConfirmDiscardScreen(flow: flow)
        case .referenceSaved(let movement):
            ReferenceDoneScreen(title: "Acuan tersimpan", detail: movement.title, next: flow.afterRecording)
        case .referenceReplaced(let old, let new):
            ReferenceDoneScreen(title: "Acuan diganti", detail: "\(new.shortDay), dulu \(old.shortDay)", next: flow.afterRecording)
        case .otherArm(let movement): OtherArmScreen(flow: flow, movement: movement)
        }
    }
}

extension WorkoutFlow {
    /// "Set 2 dari 3"
    var setTitle: String {
        guard case .workout(let assignment) = job else { return "" }
        return assignment.number > assignment.sets ? "Set \(assignment.number)" : "Set \(assignment.number) dari \(assignment.sets)"
    }

    var target: Int {
        guard case .workout(let assignment) = job else { return Method.referenceReps }
        return assignment.target
    }

    /// Height of each rep so far, where 1 is the usual one.
    var liveHeights: [Double] {
        guard let usual = live.swings.median, usual > 0 else { return [] }
        return live.swings.map { $0 / usual }
    }
}
