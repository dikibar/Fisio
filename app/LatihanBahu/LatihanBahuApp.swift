import SwiftUI

@main
struct LatihanBahuApp: App {
    private let diary: TrainingDiary
    private let watch: WatchLink

    /// The only place where the parts are connected.
    init() {
        diary = TrainingDiary(storage: JSONFiles())
        watch = WatchLink(store: ReceivedStore(), diary: diary)
    }

    var body: some Scene {
        WindowGroup {
            #if RISET
            ReceivedView(watch: watch)
            #elseif DEBUG && targetEnvironment(simulator)
            if let sample = SampleScreens.requested { sample } else { AppView(diary: diary, refresh: watch.refresh) }
            #else
            AppView(diary: diary, refresh: watch.refresh)
            #endif
        }
    }
}
