import Foundation
import Testing
@testable import LatihanBahu_Watch_App

/// Whole sets with a made-up sensor and no waiting.
@MainActor
final class WorkoutFlowTests {
    private let source = FakeSource()
    private let background = FakeBackground()
    private let haptics = FakeHaptics()
    private let files = JSONFiles(directory: .temporaryDirectory.appending(path: UUID().uuidString))
    private let settings: UserDefaults
    private let settingsName = UUID().uuidString
    private let book: TrainingBook
    private var time = 0.0

    init() {
        settings = UserDefaults(suiteName: settingsName)!
        settings.set(true, forKey: "isSetUp")
        book = TrainingBook(storage: files)
        plan(PlanItem(.forwardElevation, sets: 2))
    }

    deinit { UserDefaults().removePersistentDomain(forName: settingsName) }

    private func plan(_ items: PlanItem...) {
        book.apply(PhoneState(plan: Plan(items: items, updated: day)))
    }

    private func flow(model: ExerciseModel? = nil) -> WorkoutFlow {
        let session = RecordingSession(source: source, background: background, openWriter: { _ in throw RecordingFailure.alreadyRecorded })
        return WorkoutFlow(live: LiveSet(session: session), book: book, sensorIsAvailable: { [source] in source.isAvailable },
                           haptics: haptics, model: model, settings: settings, pause: { _ in await Task.yield() })
    }

    /// 3 s still, so that the countdown is over.
    private func getReady() {
        for _ in 0..<151 { move(0) }
    }

    /// Two seconds and 1.5 rad per rep.
    private func reps(_ n: Int, size: Double = 1, axis: SIMD3<Double> = SIMD3(0, 0, 1)) {
        for i in 0..<n * 100 { move(size * 0.75 * .pi * sin(Double(i % 100) * 0.02 * .pi), axis: axis) }
    }

    private func still(_ seconds: Double) {
        for _ in 0..<Int(seconds * 50) { move(0) }
    }

    private func move(_ speed: Double, axis: SIMD3<Double> = SIMD3(0, 0, 1)) {
        time += 0.02
        source.send(.success(MotionSample(timestamp: time, acceleration: SIMD3(-1, 0, 0), rotation: axis * speed)))
    }

    /// Ten reps like those of `reps`, turning about the given axis.
    private func saveReference(_ movement: Movement, axis: SIMD3<Double>) {
        let samples = (0..<1000).map { i in
            let w = axis * 0.75 * .pi * sin(Double(i % 100) * 0.02 * .pi) * (i < 500 ? 1 : 1.02)
            return [-1, 0, 0, w.x, w.y, w.z]
        }
        _ = book.save(ReferenceRecording(summary: ReferenceSummary(movement: movement, recorded: day, swings: Array(repeating: 1.5, count: 10)),
                                         samples: samples))
    }

    /// A set of the chosen exercise, with references for two exercises.
    private func twoReferences() -> WorkoutFlow {
        plan(PlanItem(.forwardElevation, sets: 2), PlanItem(.externalRotation, right: 10, sets: 3))
        saveReference(raise, axis: SIMD3(0, 0, 1))
        saveReference(rotate, axis: SIMD3(1, 0, 0))
        return flow()
    }

    private func until(_ what: String = "", _ condition: () -> Bool) async throws {
        for _ in 0..<300 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition(), "\(what)")
    }

    private func startSet(_ flow: WorkoutFlow) async throws {
        flow.choose(.forwardElevation)
        if case .invite(let movement) = flow.screen { flow.skipReference(movement) }
        guard case .prepare(let assignment) = flow.screen else { Issue.record("\(flow.screen)"); return }
        flow.start(.workout(assignment))
        try await until("counting") { flow.screen == .counting }
        getReady()
    }

    @Test func aFullSetVibratesOnceAndIsSaved() async throws {
        let flow = flow()
        try await startSet(flow)
        #expect(background.isRunning)
        reps(14)
        try await until { flow.live.count == 14 }
        #expect(haptics.count == 1)
        flow.askToEnd()
        guard case .result(let id) = flow.screen else { Issue.record("\(flow.screen)"); return }
        #expect(book.set(id)?.counted == 14 && book.set(id)?.outcome == .noReference && book.set(id)?.target == 12)
        #expect(book.draft() == nil && !source.isRunning && !background.isRunning)
        flow.afterResult(id)
        #expect(flow.screen == .prepare(Assignment(movement: raise, target: 12, number: 2, sets: 2)))
    }

    @Test func movingBeforeTheCountdownEndsDoesNotCount() async throws {
        let flow = flow()
        flow.choose(.forwardElevation)
        flow.skipReference(raise)
        flow.start(.workout(Assignment(movement: raise, target: 12, number: 1, sets: 2)))
        reps(1)
        still(1.1)
        reps(3)
        try await until { flow.live.count == 3 }
        still(1)
        #expect(flow.live.count == 3)
    }

    @Test func endingEarlyAsksFirst() async throws {
        let flow = flow()
        try await startSet(flow)
        reps(8)
        try await until { flow.live.count == 8 }
        flow.askToEnd()
        #expect(flow.screen == .confirmEnd && source.isRunning)
        flow.carryOn()
        #expect(flow.screen == .counting)
        flow.askToEnd()
        flow.finish()
        #expect(book.sets.first?.counted == 8 && haptics.count == 0)
    }

    @Test func aSetWithoutRepsIsNotSaved() async throws {
        let flow = flow()
        try await startSet(flow)
        flow.askToEnd()
        flow.finish()
        #expect(flow.screen == .today && book.sets.isEmpty)
    }

    @Test func fifteenSecondsWithoutARepIsReported() async throws {
        let flow = flow()
        try await startSet(flow)
        still(12)
        reps(1)
        try await until { flow.live.count == 1 }
        #expect(flow.screen == .counting)
        flow.finish()
        try await startSet(flow)
        still(16)
        try await until { flow.screen == .unread }
        #expect(!source.isRunning)
    }

    @Test func anInterruptedSetKeepsItsRepsAndCanGoOn() async throws {
        let flow = flow()
        try await startSet(flow)
        reps(7)
        try await until { flow.live.count == 7 }
        background.onExpire()
        #expect(flow.screen == .interrupted && book.draft()?.counted == 7)
        flow.continueInterrupted()
        try await until { flow.screen == .counting }
        getReady()
        reps(5)
        try await until { flow.live.count == 12 }
        #expect(haptics.count == 1)
        flow.askToEnd()
        #expect(book.sets.first?.counted == 12)
    }

    @Test func aSuspendedAppCountsAsInterrupted() async throws {
        let flow = flow()
        try await startSet(flow)
        reps(3)
        time += 5
        reps(1)
        try await until { flow.screen == .interrupted }
        #expect(book.draft()?.counted ?? 0 >= 3)
        flow.finish()
        #expect(book.sets.first?.counted ?? 0 >= 3)
    }

    @Test func aCrashLosesNoCountedRep() async throws {
        let first = flow()
        try await startSet(first)
        reps(6)
        try await until { first.live.count == 6 }
        let second = WorkoutFlow(live: LiveSet(session: RecordingSession(source: FakeSource(), background: FakeBackground(), openWriter: { _ in throw RecordingFailure.alreadyRecorded })),
                                 book: TrainingBook(storage: files), sensorIsAvailable: { true }, haptics: haptics, settings: settings)
        #expect(second.screen == .interrupted)
        second.finish()
        #expect(second.book.sets.first?.counted == 6)
    }

    @Test func aReferenceNeedsEightRepsAndTenSeconds() async throws {
        let flow = flow()
        flow.choose(.forwardElevation)
        #expect(flow.screen == .invite(raise))
        flow.start(.reference(raise))
        try await until { flow.screen == .recording }
        getReady()
        reps(6)
        try await until { flow.live.count == 6 }
        #expect(!flow.hasEnoughForReference)
        reps(4)
        try await until { flow.live.count == 10 && flow.hasEnoughForReference }
        #expect(haptics.count == 1)
        flow.finishRecording()
        #expect(flow.screen == .review && flow.recordedReps == 10 && book.references.isEmpty)
        flow.saveRecording()
        #expect(flow.screen == .referenceSaved(raise) && book.references[raise]?.summary.reps == 10)

        flow.afterRecording()
        guard case .prepare(let assignment) = flow.screen else { Issue.record("\(flow.screen)"); return }
        flow.start(.workout(assignment))
        try await until { flow.screen == .counting }
        getReady()
        reps(12)
        try await until { flow.live.count == 12 }
        flow.askToEnd()
        #expect(flow.screen == .comparing)
        try await until { !self.book.sets.isEmpty }
        #expect(book.sets.first?.outcome == .similar && book.sets.first?.referenceID == book.references[raise]?.summary.id)
        #expect(book.sets.first?.distance.map { $0 <= Method.limit } == true)
    }

    @Test func anotherExerciseIsAskedAboutAndCanStay() async throws {
        let flow = twoReferences()
        try await startSet(flow)
        reps(9, axis: SIMD3(1, 0, 0))
        try await until { flow.live.count == 9 }
        flow.finish()
        try await until { flow.screen == .whichExercise(chosen: raise, read: rotate) }
        #expect(book.sets.isEmpty && book.draft()?.counted == 9, "nothing is decided before the answer")
        flow.keepExercise()
        #expect(book.sets.first?.movement == raise && book.sets.first?.outcome == .different && book.draft() == nil)
        #expect(book.sets.first?.distance.map { $0 > Method.limit } == true)
    }

    @Test func aSwitchedSetIsComparedWithTheOtherReference() async throws {
        let flow = twoReferences()
        try await startSet(flow)
        reps(9, axis: SIMD3(1, 0, 0))
        try await until { flow.live.count == 9 }
        flow.finish()
        try await until { flow.screen == .whichExercise(chosen: raise, read: rotate) }
        flow.switchExercise()
        let set = try #require(book.sets.first)
        #expect(flow.screen == .exerciseSwitched(from: raise, id: set.id) && book.sets.count == 1 && book.draft() == nil)
        #expect(set.movement == rotate && set.counted == 9 && set.target == 10 && set.outcome == .similar)
        #expect(set.distance.map { $0 <= Method.limit } == true)
        #expect(set.referenceID == book.references[rotate]?.summary.id)
        #expect(flow.job == .workout(Assignment(movement: rotate, target: 10, number: 1, sets: 3)))
    }

    @Test func anotherWayOfDoingTheSameExerciseIsNotAskedAbout() async throws {
        let flow = twoReferences()
        try await startSet(flow)
        reps(9, size: 2.5)
        try await until { flow.live.count == 9 }
        flow.finish()
        try await until { !self.book.sets.isEmpty }
        #expect(book.sets.first?.movement == raise && book.sets.first?.outcome == .different)
    }

    @Test func aBrokenOrShortRecordingNeverReplacesTheReference() async throws {
        let old = ReferenceRecording(summary: ReferenceSummary(movement: raise, recorded: day, swings: [1]), samples: [])
        _ = book.save(old)
        let flow = flow()
        flow.start(.reference(raise))
        try await until { flow.screen == .recording }
        getReady()
        reps(4)
        still(16)
        try await until { flow.screen == .recordingShort }
        flow.startAgain()
        try await until { flow.screen == .recording }
        getReady()
        reps(3)
        try await until { flow.live.count == 3 }
        background.onExpire()
        #expect(flow.screen == .recordingBroken)
        #expect(book.references[raise]?.summary == old.summary && book.sets.isEmpty)
    }

    /// The arm hangs, goes up to `degrees` and comes back, twice as slow as `reps`.
    private func lift(_ degrees: Double...) {
        for top in degrees {
            for i in 0..<100 {
                let turn = top * .pi / 180, angle = turn * (1 - cos(Double(i) * 0.02 * .pi)) / 2, speed = turn * .pi / 2 * sin(Double(i) * 0.02 * .pi)
                time += 0.02
                source.send(.success(MotionSample(timestamp: time, acceleration: SIMD3(-cos(angle), sin(angle), 0), rotation: SIMD3(0, 0, speed))))
            }
        }
    }

    @Test func aSetKeepsTheAngleOfEveryRepAndItsTarget() async throws {
        let flow = flow()
        try await startSet(flow)
        #expect(flow.targetAngle == 90, "the guide's angle while there is no reference")
        lift(90, 90, 60)
        try await until { flow.live.count == 3 }
        #expect(haptics.reached == 2, "once for every rep that reaches the target")
        flow.finish()
        try await until { !self.book.sets.isEmpty }
        let set = try #require(book.sets.first), angles = try #require(set.angles)
        #expect(angles.count == 3 && zip(angles, [90, 90, 60]).allSatisfy { abs($0 - $1) < 5 }, "\(angles)")
        #expect(set.targetAngle == 90 && set.reachedReps == 2)
    }

    @Test func theTargetIsTheAngleOfTheReference() async throws {
        let flow = flow()
        flow.start(.reference(raise))
        try await until { flow.screen == .recording }
        getReady()
        lift(70, 70, 70, 70, 70, 70, 70, 70)
        try await until { flow.live.count == 8 }
        flow.finishRecording()
        flow.saveRecording()
        let end = try #require(book.references[raise]?.summary.endAngle)
        #expect(abs(end - 70) <= 5)
        flow.start(.workout(Assignment(movement: raise, target: 12, number: 1, sets: 2)))
        #expect(flow.targetAngle == end)
    }

    /// The rep is counted while the arm is still above a low target. That must not vibrate again, nor silence the next rep.
    @Test func anArmFarPastTheTargetVibratesOncePerRep() async throws {
        _ = book.save(ReferenceRecording(summary: ReferenceSummary(movement: raise, recorded: day, swings: Array(repeating: 0.7, count: 8),
                                                                   angles: Array(repeating: 40, count: 8)), samples: []))
        let flow = flow()
        try await startSet(flow)
        #expect(flow.targetAngle == 40)
        for rep in 1...4 {
            lift(85)
            try await until { flow.live.count == rep && flow.live.angle < 10 }
            #expect(haptics.reached == rep)
        }
    }

    @Test func aContinuedSetKeepsItsEarlierAngles() async throws {
        let flow = flow()
        try await startSet(flow)
        lift(90, 90)
        try await until { flow.live.count == 2 }
        background.onExpire()
        #expect(flow.screen == .interrupted)
        flow.continueInterrupted()
        try await until { flow.screen == .counting }
        getReady()
        lift(60)
        try await until { flow.live.count == 3 }
        flow.finish()
        try await until { !self.book.sets.isEmpty }
        #expect(book.sets.first?.angles?.count == 3)
    }

    @Test func aFailedRecordingCanBeLeft() async throws {
        let flow = flow()
        flow.choose(.forwardElevation)
        #expect(flow.screen == .invite(raise))
        flow.start(.reference(raise))
        try await until { flow.screen == .recording }
        background.onExpire()
        #expect(flow.screen == .recordingBroken)
        flow.skipRecording()
        guard case .prepare(let next) = flow.screen else { Issue.record("\(flow.screen)"); return }
        #expect(next.movement == raise)
    }

    @Test func aMissingOrRefusedSensorIsExplained() async throws {
        source.isAvailable = false
        let flow = flow()
        flow.start(.workout(Assignment(movement: raise, target: 12, number: 1, sets: 2)))
        #expect(flow.screen == .sensorMissing && book.sensor == .missing)
        source.isAvailable = true
        flow.retrySensor()
        source.send(.failure(RecordingFailure.motionDenied))
        try await until { flow.screen == .sensorDenied }
        #expect(book.sensor == .denied)
    }

    @Test func aSetThatDisappearsNeverLeavesAnEmptyScreen() async throws {
        let flow = flow()
        try await startSet(flow)
        reps(3)
        try await until { flow.live.count == 3 }
        flow.finish()
        guard case .result(let id) = flow.screen else { Issue.record("\(flow.screen)"); return }
        book.handle(.deleted(id))
        flow.setsChanged()
        #expect(flow.screen == .today)

        try await startSet(flow)
        reps(3)
        try await until { flow.live.count == 3 }
        book.apply(PhoneState(plan: book.plan, wipedAt: .now + 1))      // erased on the iPhone during the set
        flow.finish()
        #expect(flow.screen == .today && book.sets.isEmpty && book.draft() == nil)
    }

    @Test func tappingTwiceChangesNothing() async throws {
        let flow = twoReferences()
        flow.choose(.forwardElevation)
        guard case .prepare(let assignment) = flow.screen else { Issue.record("\(flow.screen)"); return }
        flow.start(.workout(assignment))
        flow.start(.workout(assignment))
        try await until("counting") { flow.screen == .counting }
        getReady()
        reps(12)
        try await until("reps") { flow.live.count == 12 }
        flow.askToEnd()
        flow.finish()
        try await until("saved") { !self.book.sets.isEmpty }
        #expect(book.sets.count == 1 && book.sets.first?.outcome == .similar)

        flow.start(.reference(raise))
        try await until("recording") { flow.screen == .recording }
        getReady()
        reps(10)
        try await until("enough") { flow.live.count == 10 && flow.hasEnoughForReference }
        flow.finishRecording()
        flow.finishRecording()
        #expect(flow.screen == .review)
    }

    @Test func anEmptiedPlanDoesNotHideAnUnsavedSet() async throws {
        let flow = twoReferences()
        try await startSet(flow)
        reps(9, axis: SIMD3(1, 0, 0))
        try await until { flow.live.count == 9 }
        flow.finish()
        let question = WorkoutFlow.Screen.whichExercise(chosen: raise, read: rotate)
        try await until { flow.screen == question }
        plan()
        flow.planChanged()
        #expect(flow.screen == question)
        flow.switchExercise()
        #expect(book.sets.first?.movement == raise, "the other exercise is no longer in the plan")
    }

    @Test func theModelNoticesAnotherExerciseWithoutAnyReference() async throws {
        plan(PlanItem(.forwardElevation), PlanItem(.externalRotation))
        let rotate = Movement(exercise: .externalRotation, side: .right)
        let flow = flow(model: FakeModel(answer: ["external_rotation": 0.9, "forward_elevation": 0.1]))
        try await startSet(flow)
        reps(9)
        try await until { flow.live.count == 9 }
        flow.finish()
        #expect(flow.screen == .comparing)
        try await until { flow.screen == .whichExercise(chosen: raise, read: rotate) }
        flow.switchExercise()
        let set = try #require(book.sets.first)
        #expect(set.movement == rotate && set.outcome == .noReference && set.counted == 9 && flow.screen == .exerciseSwitched(from: raise, id: set.id))
    }

    @Test(arguments: [["forward_elevation": 0.9], ["external_rotation": 0.5, "pendulum": 0.5], ["pendulum": 0.9], ["trapezius_row": 0.9]])
    func theModelDoesNotAskWithoutNeed(_ answer: [String: Double]) async throws {
        plan(PlanItem(.forwardElevation), PlanItem(.externalRotation))      // the row is not planned
        let flow = flow(model: FakeModel(answer: answer))
        try await startSet(flow)
        reps(9)
        try await until { flow.live.count == 9 }
        flow.finish()
        try await until { !self.book.sets.isEmpty }
        #expect(book.sets.first?.movement == raise && book.sets.first?.outcome == .noReference)
    }

    @Test func nothingIsReadWhenThereIsNothingToAsk() async throws {
        let flow = flow(model: FakeModel(answer: ["external_rotation": 0.9]))       // the plan has one exercise
        try await startSet(flow)
        reps(9)
        try await until { flow.live.count == 9 }
        flow.finish()
        #expect(flow.screen != .comparing && book.sets.first?.outcome == .noReference)
    }

    @Test func aFinishedSetIsSafeWhileItIsRead() async throws {
        plan(PlanItem(.forwardElevation), PlanItem(.externalRotation))
        let flow = flow(model: FakeModel(answer: ["external_rotation": 0.9]))
        try await startSet(flow)
        reps(9)
        flow.finish()                       // before the last reps have reached the screen
        #expect(flow.screen == .comparing && book.draft()?.counted == 9)
    }

    @Test func theOwnReferenceHasTheFirstWord() async throws {
        plan(PlanItem(.forwardElevation), PlanItem(.externalRotation))
        saveReference(raise, axis: SIMD3(0, 0, 1))
        let flow = flow(model: FakeModel(answer: ["external_rotation": 0.9]))
        try await startSet(flow)
        reps(10)
        try await until { flow.live.count == 10 }
        flow.finish()
        try await until { !self.book.sets.isEmpty }
        #expect(book.sets.first?.movement == raise && book.sets.first?.outcome == .similar)
    }

    @Test func aSetThatCannotBeSavedIsOfferedAgain() async throws {
        let storage = FullableFiles(), book = TrainingBook(storage: storage)
        book.apply(PhoneState(plan: Plan(items: [PlanItem(.forwardElevation)], updated: day)))
        let flow = WorkoutFlow(live: LiveSet(session: RecordingSession(source: source, background: background, openWriter: { _ in throw RecordingFailure.alreadyRecorded })),
                               book: book, sensorIsAvailable: { true }, haptics: haptics, settings: settings, pause: { _ in await Task.yield() })
        try await startSet(flow)
        reps(5)
        try await until { flow.live.count == 5 }
        storage.isFull = true
        flow.finish()
        #expect(flow.screen == .interrupted && flow.interruptedReps == 5)
        storage.isFull = false
        flow.finish()
        #expect(book.sets.first?.counted == 5 && book.draft() == nil)
    }

    @Test func yesterdaysInterruptedSetIsFiledUnderYesterday() {
        book.saveDraft(finished(at: .now - 86_400, reps: 5, outcome: .countedOnly))
        let flow = flow()
        #expect(flow.screen == .today && flow.today.isEmpty)
        #expect(book.sets.first?.counted == 5 && book.sets.first?.outcome == .noReference && book.draft() == nil)
    }

    @Test func theArmWithTheWatchIsRemembered() {
        settings.removeObject(forKey: "wornSide")
        let first = flow()
        #expect(!first.mustMoveWatch(to: .left), "nothing is known yet, so nothing is claimed")
        first.watchIsOn(.left)
        let second = flow()
        #expect(!second.mustMoveWatch(to: .left) && second.mustMoveWatch(to: .right))
    }

    @Test func aRequestedReferenceComesBeforeTheNextSet() {
        plan(PlanItem(.forwardElevation, right: 12, left: 12, sets: 2))
        let left = Movement(exercise: .forwardElevation, side: .left)
        saveReference(raise, axis: SIMD3(0, 0, 1))
        book.apply(PhoneState(plan: book.plan, request: .init(movement: left, asked: day + 5)))
        let flow = flow()
        flow.choose(.forwardElevation)
        #expect(flow.screen == .invite(left))
        flow.skipReference(left)
        #expect(flow.screen == .prepare(Assignment(movement: raise, target: 12, number: 1, sets: 2)))
    }

    @Test func aNewDayStartsWithAnEmptyList() {
        var clock = day
        let session = RecordingSession(source: source, background: background, openWriter: { _ in throw RecordingFailure.alreadyRecorded })
        let flow = WorkoutFlow(live: LiveSet(session: session), book: book, sensorIsAvailable: { true }, haptics: haptics, settings: settings, now: { clock })
        _ = book.add(finished(at: day))
        flow.show(.allDone)
        clock = day + 60
        flow.becameActive()
        #expect(flow.screen == .allDone && flow.today.count == 1)
        clock = day + 86_400
        flow.becameActive()
        #expect(flow.screen == .today && flow.today.isEmpty)
    }

    @Test func theDayEndsAfterTheLastExercise() async throws {
        plan(PlanItem(.forwardElevation, right: 12, left: 12, sets: 1))
        let flow = flow()
        let now = Date.now, left = Movement(exercise: .forwardElevation, side: .left)
        let first = finished(at: now), second = finished(left, at: now + 1)
        _ = book.add(first)
        flow.afterResult(first.id)
        #expect(flow.screen == .invite(left))
        _ = book.add(second)
        flow.afterResult(second.id)
        #expect(flow.screen == .exerciseDone(.forwardElevation) && flow.isAllDone)
        flow.afterExercise()
        #expect(flow.screen == .allDone)
    }

    @Test func aPlanFromTheIPhoneOpensTheApp() {
        plan()
        settings.removeObject(forKey: "isSetUp")
        let flow = flow()
        #expect(flow.screen == .waitingForPlan)
        plan(PlanItem(.externalRotation, right: nil, left: 10))
        flow.planChanged()
        #expect(flow.screen == .wearWatch(.left))
        flow.watchIsOn(.left)
        flow.acceptSensor()
        #expect(flow.screen == .ready)
        flow.recordFirstReference()
        #expect(flow.screen == .invite(Movement(exercise: .externalRotation, side: .left)))
    }
}

@MainActor
private final class FakeHaptics: Haptics {
    private(set) var count = 0
    private(set) var reached = 0
    func success() { count += 1 }
    func reachedTarget() { reached += 1 }
}
