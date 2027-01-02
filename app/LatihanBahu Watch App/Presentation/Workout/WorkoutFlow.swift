import Foundation
import Observation

/// Decides which screen comes next on the Watch. The screens only show state and call these functions.
@Observable
final class WorkoutFlow {
    enum Screen: Equatable {
        case waitingForPlan, wearWatch(Side), sensorIntro, sensorDenied, sensorMissing, ready
        case today, invite(Movement), prepare(Assignment), countdown
        case counting, confirmEnd, interrupted, unread, comparing
        case whichExercise(chosen: Movement, read: Movement), exerciseSwitched(from: Movement, id: UUID)
        case result(UUID), correct(UUID), confirmDelete(UUID), exerciseDone(Exercise), allDone
        case recording, confirmStopRecording, recordingBroken, recordingShort, review, confirmDiscard
        case referenceSaved(Movement), referenceReplaced(old: Date, new: Date), otherArm(Movement)
    }

    enum Job: Equatable {
        case workout(Assignment)
        case reference(Movement)

        var movement: Movement {
            switch self {
            case .workout(let assignment): assignment.movement
            case .reference(let movement): movement
            }
        }
    }

    private(set) var screen = Screen.today
    private(set) var job: Job?
    private(set) var countdown = 3
    /// The arm that wears the Watch, as far as the user has told us.
    private var wornSide: Side? {
        didSet { settings.set(wornSide?.rawValue, forKey: "wornSide") }
    }
    /// When the app was last opened. Read by the screens, so that a new day redraws them.
    private var opened: Date
    let live: LiveSet
    let book: TrainingBook

    @ObservationIgnored private let sensorIsAvailable: () -> Bool
    @ObservationIgnored private let haptics: Haptics
    @ObservationIgnored private let model: ExerciseModel?
    @ObservationIgnored private let settings: UserDefaults
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let pause: (Duration) async throws -> Void
    @ObservationIgnored private var declined: Set<Movement> = []
    private var draft: WorkoutSet?
    /// A finished set that looks like another exercise, until the user has said which one it was.
    private var doubtful: (set: WorkoutSet, samples: [[Double]])?
    private var recorded: ReferenceRecording?
    @ObservationIgnored private var saidEnough = false
    /// This rep already came as far as the target.
    @ObservationIgnored private var hasReached = false
    @ObservationIgnored private var isCounted = false
    @ObservationIgnored private var waiting: Task<Void, Error>?

    init(live: LiveSet, book: TrainingBook, sensorIsAvailable: @escaping () -> Bool, haptics: Haptics,
         model: ExerciseModel? = nil, settings: UserDefaults = .standard, now: @escaping () -> Date = { .now },
         pause: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
        self.live = live
        self.book = book
        self.sensorIsAvailable = sensorIsAvailable
        self.haptics = haptics
        self.model = model
        self.settings = settings
        self.now = now
        self.pause = pause
        opened = now()
        wornSide = settings.string(forKey: "wornSide").flatMap(Side.init)
        live.onChange = { [weak self] in self?.liveChanged($0) }
        open()
    }

    var today: [WorkoutSet] { book.today(max(opened, now())) }
    var hasEnoughForReference: Bool { live.count >= Method.referenceReps && live.seconds >= Method.referenceSeconds }
    var interruptedReps: Int { draft?.counted ?? 0 }
    var isAllDone: Bool { book.plan?.items.allSatisfy { Assignment.next(for: $0, doneToday: today) == nil } ?? false }
    /// The person's own reference decides; the guide only helps until there is one.
    var targetAngle: Double { job.map { targetAngle($0.movement) } ?? 90 }
    func targetAngle(_ movement: Movement) -> Double {
        book.references[movement]?.summary.endAngle ?? movement.exercise.guide.measuredEnd
    }
    var isAtTarget: Bool { live.angle >= targetAngle - Method.angleSlack }
    var recordedReps: Int { recorded?.summary.reps ?? live.count }

    /// True while a set is running.
    private var isLive: Bool {
        [.countdown, .counting, .confirmEnd, .recording, .confirmStopRecording].contains(screen)
    }

    /// True while leaving the screen would lose a set or a recording that is not saved yet.
    private var hasUnsaved: Bool {
        if case .whichExercise = screen { return true }
        return isLive || [.comparing, .interrupted, .review, .confirmDiscard].contains(screen)
    }

    // MARK: Start

    func open() {
        if let draft = book.draft(), !draft.swings.isEmpty {
            self.draft = draft
            guard Calendar.current.isDate(draft.start, inSameDayAs: now()) else {   // going on would file today's reps under that day
                goHome()
                return finishDraft()
            }
            job = .workout(Assignment(movement: draft.movement, target: draft.target,
                                      number: book.sets.on(draft.start).count { $0.movement == draft.movement } + 1,
                                      sets: item(draft.movement.exercise)?.sets ?? 1))
            screen = .interrupted
        } else {
            goHome()
        }
    }

    /// The iPhone changed the plan. Unsaved work is never disturbed.
    func planChanged() {
        guard !hasUnsaved else { return }
        if book.plan?.items.isEmpty ?? true {
            screen = .waitingForPlan
        } else if screen == .waitingForPlan {
            goHome()
        } else if case .prepare(let old) = screen {
            choose(old.movement.exercise)
        }
    }

    /// The app may have stayed in memory since yesterday.
    func becameActive() {
        let isNewDay = !Calendar.current.isDate(opened, inSameDayAs: now())
        opened = now()
        if isNewDay, !hasUnsaved { goHome() }
    }

    func mustMoveWatch(to side: Side) -> Bool { wornSide.map { $0 != side } ?? false }

    /// The iPhone asked for a new reference, so an earlier "Nanti" no longer counts.
    func requestChanged() {
        if let movement = book.request?.movement { declined.remove(movement) }
    }

    /// A set was removed on the iPhone while the Watch may be showing it.
    func setsChanged() {
        switch screen {
        case .result(let id), .correct(let id), .confirmDelete(let id), .exerciseSwitched(_, let id):
            if book.set(id) == nil { goHome() }
        default: break
        }
    }

    func goHome() {
        if let first = book.plan?.items.first {
            screen = settings.bool(forKey: "isSetUp") ? .today : .wearWatch(first.movements.first?.side ?? .right)
        } else {
            screen = .waitingForPlan
        }
    }

    func watchIsOn(_ side: Side) {
        wornSide = side
        screen = .sensorIntro
    }

    func acceptSensor() {
        guard sensorIsAvailable() else { return showMissingSensor() }
        settings.set(true, forKey: "isSetUp")
        screen = .ready
    }

    func retrySensor() {
        if let job { start(job) } else { screen = .sensorIntro }
    }

    func recordFirstReference() {
        let movements = book.plan?.items.flatMap(\.movements) ?? []
        if let movement = movements.first(where: book.wantsReference) { screen = .invite(movement) } else { screen = .today }
    }

    // MARK: Workout

    func choose(_ exercise: Exercise) {
        guard let item = item(exercise), let first = item.movements.first else { return goHome() }
        if let asked = book.request?.movement, item.movements.contains(asked), book.wantsReference(asked), !declined.contains(asked) {
            return screen = .invite(asked)
        }
        let assignment = Assignment.next(for: item, doneToday: today) ?? Assignment(
            movement: first, target: item[first.side] ?? 12,
            number: today.count { $0.movement == first } + 1, sets: item.sets)
        if book.wantsReference(assignment.movement), !declined.contains(assignment.movement) {
            screen = .invite(assignment.movement)
        } else {
            screen = .prepare(assignment)
        }
    }

    func skipReference(_ movement: Movement) {
        declined.insert(movement)
        choose(movement.exercise)
    }

    func start(_ job: Job) {
        guard !isLive else { return }       // a second tap
        self.job = job
        wornSide = job.movement.side
        saidEnough = false
        recorded = nil
        if case .workout(let assignment) = job {
            draft = WorkoutSet(movement: assignment.movement, start: now(), end: now(), target: assignment.target, counted: 0, swings: [],
                               angles: [], targetAngle: targetAngle)
        }
        run()
    }

    func continueInterrupted() {
        guard !isLive else { return }
        run(continuing: draft)
    }

    func askToEnd() {
        guard case .workout(let assignment) = job else { return screen = .confirmStopRecording }
        if live.count >= assignment.target { finish() } else { screen = .confirmEnd }
    }

    func carryOn() {
        if case .reference = job { screen = .recording } else { screen = .counting }
    }

    /// Ends the set and shows its result. A set without reps is not saved.
    func finish() {
        guard [.counting, .confirmEnd, .interrupted].contains(screen) else { return }
        waiting?.cancel()
        let wasInterrupted = screen == .interrupted
        let signal = live.end()
        guard var set = draft else { return goHome() }
        if !wasInterrupted {
            (set.swings, set.angles) = (signal.swings, signal.angles)
            set.counted = signal.swings.count
            set.end = now()
        }
        guard set.counted > 0 else {
            forgetDraft()
            return goHome()
        }
        let reference = book.references[set.movement]
        set.referenceID = reference?.summary.id
        set.referenceSwing = reference?.summary.usualSwing
        (set.outcome, set.distance) = (reference == nil ? .noReference : .countedOnly, nil)
        let planned = Exercise.allCases.map { Movement(exercise: $0, side: set.movement.side) }
            .filter { $0 != set.movement && target($0) != nil }
        guard signal.isWhole, !wasInterrupted, reference != nil || (model != nil && !planned.isEmpty) else { return save(set) }
        book.saveDraft(set)                 // complete, in case the app is closed before the answer
        screen = .comparing
        let others = book.references.values.filter {
            let other = $0.summary.movement
            return other.side == set.movement.side && other != set.movement && target(other) != nil
        }
        waiting = Task { [set, pause, model] in
            async let comparison = Self.compare(signal.samples, reference, others, model, planned)
            try await pause(.seconds(1.5))      // long enough to see what is happening
            var set = set
            let result = await comparison
            (set.outcome, set.distance) = (result.outcome, result.distance)
            try Task.checkCancellation()
            if let read = result.read {
                doubtful = (set, signal.samples)
                screen = .whichExercise(chosen: set.movement, read: read)
            } else {
                save(set)
            }
        }
    }

    /// The set was the chosen exercise after all.
    func keepExercise() {
        guard let doubtful else { return goHome() }
        self.doubtful = nil
        save(doubtful.set)
    }

    /// The set was the exercise that the Watch read. Its reps move along.
    func switchExercise() {
        guard case .whichExercise(let chosen, let read) = screen, let doubtful, let item = item(read.exercise),
              let target = target(read) else { return keepExercise() }
        let reference = book.references[read]
        self.doubtful = nil
        let old = doubtful.set
        var set = WorkoutSet(movement: read, start: old.start, end: old.end, target: target, counted: old.counted, swings: old.swings)
        set.referenceID = reference?.summary.id
        set.referenceSwing = reference?.summary.usualSwing
        (set.angles, set.targetAngle) = (ArmAngle.peaks(doubtful.samples, read), targetAngle(read))
        (set.outcome, set.distance) = Self.outcome(doubtful.samples, reference)
        job = .workout(Assignment(movement: read, target: target, number: today.count { $0.movement == read } + 1, sets: item.sets))
        save(set)
        if screen == .result(set.id) { screen = .exerciseSwitched(from: chosen, id: set.id) }
    }

    func show(_ screen: Screen) { self.screen = screen }

    func correct(_ id: UUID, to reps: Int) {
        book.correct(id, to: reps)
        screen = .result(id)
    }

    func delete(_ id: UUID) {
        guard let exercise = book.set(id)?.movement.exercise else { return goHome() }
        book.delete(id)
        choose(exercise)
    }

    func afterResult(_ id: UUID) {
        guard let exercise = book.set(id)?.movement.exercise, let item = item(exercise) else { return goHome() }
        if Assignment.next(for: item, doneToday: today) == nil { screen = .exerciseDone(exercise) } else { choose(exercise) }
    }

    func afterExercise() {
        screen = isAllDone ? .allDone : .today
    }

    // MARK: Reference

    func finishRecording() {
        guard screen == .recording, case .reference(let movement) = job else { return }
        let signal = live.end()
        guard signal.isWhole else { return screen = .recordingBroken }
        recorded = ReferenceRecording(summary: ReferenceSummary(movement: movement, recorded: now(), swings: signal.swings, angles: signal.angles),
                                      samples: signal.samples)
        screen = .review
    }

    func stopRecording() {
        live.end()
        goHome()
    }

    /// Leaves a failed recording. The set can be trained without a reference.
    func skipRecording() {
        if let job { skipReference(job.movement) } else { goHome() }
    }

    func startAgain() {
        if let job { start(job) }
    }

    func saveRecording() {
        guard let recorded else { return }
        let movement = recorded.summary.movement
        let old = book.references[movement]?.summary.recorded
        guard book.save(recorded) else { return }   // the review stays open and shows the problem
        self.recorded = nil
        screen = old.map { .referenceReplaced(old: $0, new: recorded.summary.recorded) } ?? .referenceSaved(movement)
    }

    func afterRecording() {
        guard let movement = job?.movement, let item = item(movement.exercise) else { return goHome() }
        if let other = item.movements.first(where: { $0 != movement && book.references[$0] == nil && !declined.contains($0) }) {
            screen = .otherArm(other)
        } else {
            choose(movement.exercise)
        }
    }

    // MARK: Private

    private func item(_ exercise: Exercise) -> PlanItem? { book.plan?.items.first { $0.exercise == exercise } }

    /// Nil when the plan does not train this arm.
    private func target(_ movement: Movement) -> Int? { item(movement.exercise)?[movement.side] }

    private func run(continuing earlier: WorkoutSet? = nil) {
        guard let movement = job?.movement else { return goHome() }
        waiting?.cancel()
        screen = .countdown
        (hasReached, isCounted) = (false, false)
        live.begin(movement, continuing: earlier?.swings ?? [], angles: earlier?.angles ?? [])
        guard screen == .countdown else { return }  // the sensor failed at once
        waiting = Task { [pause] in
            for n in stride(from: Int(RepWriter.getReadySeconds), to: 0, by: -1) {
                countdown = n
                try await pause(.seconds(1))
                try Task.checkCancellation()
            }
            if screen == .countdown { carryOn() }
        }
    }

    private func liveChanged(_ change: LiveSet.Change) {
        switch change {
        case .moved:
            guard case .workout = job else { return }
            if !isAtTarget {
                if isCounted { (hasReached, isCounted) = (false, false) }
            } else if !hasReached {
                hasReached = true
                haptics.reachedTarget()
            }
        case .rep:
            isCounted = true      // the arm may still be past the target, so the next rep begins below it
            book.report(.working)
            guard case .workout(let assignment) = job else { return checkEnough() }
            keepDraft()
            if live.count == assignment.target { haptics.success() }
        case .second:
            if case .reference = job { checkEnough() }
        case .quiet:
            if case .reference = job, live.count > 0 {
                if screen == .recording, live.count < Method.referenceReps { leave(for: .recordingShort) }
            } else if live.count == 0, screen == .counting || screen == .recording {
                leave(for: .unread)
            }
        case .interrupted:
            waiting?.cancel()
            guard case .workout = job else { return screen = .recordingBroken }
            keepDraft()
            screen = live.count > 0 ? .interrupted : .unread
        case .failed(.sensorUnavailable):
            showMissingSensor()
        case .failed:
            waiting?.cancel()
            book.report(.denied)
            screen = .sensorDenied
        }
    }

    private func checkEnough() {
        guard hasEnoughForReference, !saidEnough else { return }
        saidEnough = true
        haptics.success()
    }

    private func leave(for next: Screen) {
        live.end()
        screen = next
    }

    private func showMissingSensor() {
        waiting?.cancel()
        book.report(.missing)
        screen = .sensorMissing
    }

    private func keepDraft() {
        guard var set = draft else { return }
        (set.swings, set.angles) = (live.swings, live.angles.count == live.count ? live.angles : nil)
        set.counted = live.count
        set.end = now()
        draft = set
        book.saveDraft(set)
    }

    private func forgetDraft() {
        draft = nil
        book.removeDraft()
    }

    private func save(_ set: WorkoutSet) {
        guard book.add(set) else {           // no space: keep offering the set
            draft = set
            return screen = .interrupted
        }
        forgetDraft()
        screen = .result(set.id)
        setsChanged()                        // the iPhone may have erased everything during the set
    }

    /// Saves a set from an earlier day as it was.
    private func finishDraft() {
        guard var set = draft else { return }
        set.outcome = book.references[set.movement] == nil ? .noReference : .countedOnly
        if book.add(set) { forgetDraft() }
    }

    private nonisolated static func outcome(_ samples: [[Double]], _ reference: ReferenceRecording?) -> (WorkoutSet.Outcome, distance: Double?) {
        guard let reference else { return (.noReference, nil) }
        guard let score = Comparator.score(samples, reference: reference.samples) else { return (.countedOnly, nil) }
        return (score > Method.limit ? .different : .similar, score)
    }

    /// The outcome, and the exercise it may have been instead. The person's own reference has the first word, then the
    /// trained model, and when that is not sure the references of the other exercises.
    private nonisolated static func compare(_ samples: [[Double]], _ reference: ReferenceRecording?, _ others: [ReferenceRecording],
                                            _ model: ExerciseModel?, _ planned: [Movement]) async -> (outcome: WorkoutSet.Outcome, distance: Double?, read: Movement?) {
        await Task.detached {
            let (outcome, distance) = outcome(samples, reference)
            guard outcome == .different || outcome == .noReference else { return (outcome, distance, nil) }
            if let exercise = model.flatMap({ Recogniser.exercise(samples, with: $0) }) {
                return (outcome, distance, planned.first { $0.exercise == exercise })
            }
            guard let reference else { return (outcome, distance, nil) }
            let closest = others
                .compactMap { other in Comparator.ratio(samples, to: other.samples, than: reference.samples).map { (other.summary.movement, $0) } }
                .min { $0.1 < $1.1 }
            return (outcome, distance, closest.flatMap { $0.1 < Method.otherExercise ? $0.0 : nil })
        }.value
    }
}
