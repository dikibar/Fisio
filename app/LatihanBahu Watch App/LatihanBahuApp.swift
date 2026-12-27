import SwiftUI

@main
struct LatihanBahu_Watch_AppApp: App {
    #if RISET
    private let research = ResearchParts()
    #else
    private let workout = WorkoutParts()
    #endif

    var body: some Scene {
        WindowGroup {
            #if RISET
            RecordView(session: research.session, store: research.store, phone: research.phone)
            #elseif DEBUG && targetEnvironment(simulator)
            if let sample = SampleScreens.requested {
                WorkoutView(flow: sample, checkForPlan: {})
                    .environment(\.isLuminanceReduced, SampleScreens.name == "dimmed")
            } else {
                WorkoutView(flow: workout.flow, checkForPlan: workout.link.catchUp)
            }
            #else
            WorkoutView(flow: workout.flow, checkForPlan: workout.link.catchUp)
            #endif
        }
    }
}

// The only places where the parts are connected. Both always compile; the RISET build flag picks one.

/// Workouts for the person who exercises.
struct WorkoutParts {
    let flow: WorkoutFlow
    let link: TrainingLink

    init() {
        #if targetEnvironment(simulator)
        let source = SimulatedMotionSource()
        #else
        let source = DeviceMotionSource()
        #endif
        let book = TrainingBook(storage: JSONFiles())
        let session = RecordingSession(source: source, background: PhysicalTherapyBackground(),
                                       openWriter: { _ in throw RecordingFailure.other("Hanya untuk versi riset") })
        flow = WorkoutFlow(live: LiveSet(session: session), book: book,
                           sensorIsAvailable: { source.isAvailable }, haptics: WristHaptics(), model: CoreMLExerciseModel())
        link = TrainingLink(book: book)
    }
}

/// CSV recorder for collecting study data.
struct ResearchParts {
    let store: RecordingStore
    let session: RecordingSession
    let phone: PhoneLink

    init() {
        let store = RecordingStore()
        let session = RecordingSession(source: DeviceMotionSource(), background: PhysicalTherapyBackground(),
                                       openWriter: store.openWriter)
        let phone = PhoneLink(store: store, isPaused: { session.isActive })
        session.onFinished = { phone.sendPending() }
        self.store = store
        self.session = session
        self.phone = phone
    }
}
