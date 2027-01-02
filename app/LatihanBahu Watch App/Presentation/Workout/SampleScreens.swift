#if DEBUG && targetEnvironment(simulator)
import SwiftUI

/// Any workout screen with made-up content, to check the layout. Launch with `-sampel result`.
@MainActor
enum SampleScreens {
    static let name = UserDefaults.standard.string(forKey: "sampel")
    static let requested = name.map(flow)

    private static func flow(_ name: String) -> WorkoutFlow {
        let source = InstantSource(), files = JSONFiles(directory: .temporaryDirectory.appending(path: UUID().uuidString))
        let book = TrainingBook(storage: files)
        let session = RecordingSession(source: source, background: NoBackground(), openWriter: { _ in throw RecordingFailure.sensorUnavailable })
        book.apply(PhoneState(plan: Plan(items: [PlanItem(.forwardElevation, right: 12, left: name == "left" ? 12 : nil),
                                                 PlanItem(.externalRotation), PlanItem(.trapeziusRow)], updated: .now)))
        let settings = UserDefaults(suiteName: "sampel")!
        settings.set(true, forKey: "isSetUp")
        let flow = WorkoutFlow(live: LiveSet(session: session), book: book, sensorIsAvailable: { true }, haptics: WristHaptics(),
                               settings: settings, pause: { _ in try await Task.sleep(for: .seconds(name == "countdown" ? 60 : 0)) })
        let right = Movement(exercise: .forwardElevation, side: .right), left = Movement(exercise: .forwardElevation, side: .left)
        let second = Assignment(movement: right, target: 12, number: 2, sets: 3)

        func add(_ outcome: WorkoutSet.Outcome, reps: Int = 12, _ movement: Movement? = nil, minutes: Double = 0) -> UUID {
            let heights = [1, 0.97, 1, 0.98, 1, 0.95, 1, 0.98, 0.97] + (outcome == .different ? [0.7, 0.62, 0.52] : [1, 0.98, 0.99])
            let set = WorkoutSet(movement: movement ?? right, start: .now + minutes * 60, end: .now, target: 12, counted: reps,
                                 swings: Array(heights.prefix(reps)), referenceSwing: 1, outcome: outcome,
                                 angles: outcome == .countedOnly ? nil : heights.prefix(reps).map { $0 * 91 }, targetAngle: 90)
            _ = book.add(set)
            return set.id
        }
        func workout(_ reps: Int, then screen: WorkoutFlow.Screen) {
            source.reps = reps
            flow.start(.workout(second))
            show(screen)
        }
        func reference(_ reps: Int, then screen: WorkoutFlow.Screen) {
            source.reps = reps
            flow.start(.reference(right))
            show(screen)
        }
        func show(_ screen: WorkoutFlow.Screen) {
            Task {
                try? await Task.sleep(for: .seconds(0.5))   // the made-up reps have arrived by now
                flow.show(screen)
            }
        }

        switch name {
        case "waiting": flow.show(.waitingForPlan)
        case "wear": flow.show(.wearWatch(.right))
        case "sensor": flow.show(.sensorIntro)
        case "denied": flow.show(.sensorDenied)
        case "missing": flow.show(.sensorMissing)
        case "ready": flow.show(.ready)
        case "invite": flow.show(.invite(right))
        case "prepare": flow.show(.prepare(second))
        case "rotation": flow.show(.prepare(Assignment(movement: Movement(exercise: .externalRotation, side: .right), target: 12, number: 1, sets: 3)))
        case "row": flow.show(.prepare(Assignment(movement: Movement(exercise: .trapeziusRow, side: .right), target: 12, number: 1, sets: 3)))
        case "left": flow.show(.prepare(Assignment(movement: left, target: 12, number: 1, sets: 3)))
        case "countdown": flow.start(.workout(second))
        case "counting", "dimmed": workout(8, then: .counting)
        case "atTarget":
            source.rest = 90
            workout(8, then: .counting)
        case "countingLeft":
            source.reps = 8
            flow.start(.workout(Assignment(movement: left, target: 12, number: 2, sets: 3)))
            show(.counting)
        case "countingRotation", "countingRow":
            (source.exercise, source.rest) = name == "countingRow" ? (.trapeziusRow, 12) : (.externalRotation, 28)
            source.reps = 5
            flow.start(.workout(Assignment(movement: Movement(exercise: source.exercise, side: .right), target: 12, number: 2, sets: 3)))
            show(.counting)
        case "reached": workout(12, then: .counting)
        case "extra": workout(14, then: .counting)
        case "confirmEnd": workout(8, then: .confirmEnd)
        case "interrupted": workout(7, then: .interrupted)
        case "unread": workout(0, then: .unread)
        case "comparing": workout(12, then: .comparing)
        case "which": flow.show(.whichExercise(chosen: right, read: Movement(exercise: .externalRotation, side: .right)))
        case "switched":
            flow.show(.exerciseSwitched(from: right, id: add(.similar, Movement(exercise: .externalRotation, side: .right))))
        case "similar": workout(12, then: .result(add(.similar)))
        case "different": workout(12, then: .result(add(.different)))
        case "noReference": workout(12, then: .result(add(.noReference)))
        case "counted": workout(12, then: .result(add(.countedOnly)))
        case "correct": flow.show(.correct(add(.similar)))
        case "delete": workout(3, then: .confirmDelete(add(.countedOnly, reps: 3)))
        case "exerciseDone", "allDone":
            _ = add(.similar)
            _ = add(.different, minutes: 1)
            _ = add(.similar, minutes: 2)
            flow.show(name == "allDone" ? .allDone : .exerciseDone(.forwardElevation))
        case "recording": reference(5, then: .recording)
        case "enough": reference(10, then: .recording)
        case "stop": reference(5, then: .confirmStopRecording)
        case "broken": reference(4, then: .recordingBroken)
        case "short": reference(6, then: .recordingShort)
        case "review": reference(10, then: .review)
        case "discard": reference(10, then: .confirmDiscard)
        case "saved": flow.show(.referenceSaved(right))
        case "replaced": flow.show(.referenceReplaced(old: .now - 6 * 86_400, new: .now))
        case "otherArm": flow.show(.otherArm(left))
        case "today": _ = add(.similar)
        default: fatalError("There is no sample screen called \(name)")      // a test must not check another screen unnoticed
        }
        return flow
    }
}

/// Delivers a whole set at once.
private final class InstantSource: MotionSource {
    var reps = 0, rest = 62.0, exercise = Exercise.forwardElevation
    let isAvailable = true

    /// The reps go to the target of the guide, and after them the arm stays at `rest`.
    func start(on queue: OperationQueue, handler: @escaping @Sendable (Result<MotionSample, Error>) -> Void) {
        let reps = reps, exercise = exercise, guide = exercise.guide, begin = guide.measuredStart, rest = rest - begin, way = guide.measuredEnd - begin
        queue.addOperation {
            var before = begin
            for i in 0..<(152 + reps * 100 + 50) {
                let n = Double(max(0, i - 151)), isResting = n >= Double(reps * 100)
                let degrees = begin + (1 - cos(n / 50 * .pi)) / 2 * (isResting ? rest : way + 2 * sin(n / 100 * 2))
                let speed = (degrees - before) / 0.02 * .pi / 180, angle = degrees * .pi / 180
                before = degrees
                let (down, turn): (SIMD3<Double>, SIMD3<Double>) = switch exercise {
                case .forwardElevation: (SIMD3(-cos(angle), sin(angle), 0), SIMD3(0, 0, speed))
                case .externalRotation: (SIMD3(0, 1, 0), SIMD3(0, speed, 0))
                case .trapeziusRow: (SIMD3(-cos(angle), -sin(angle), 0), SIMD3(0, 0, -speed))
                }
                handler(.success(MotionSample(timestamp: Double(i) * 0.02, acceleration: down, rotation: turn)))
            }
        }
    }

    func stop() {}
}

private struct NoBackground: BackgroundKeeper {
    func start(onExpire: @escaping () -> Void, onProblem: @escaping (String) -> Void) {}
    func stop() {}
}
#endif
