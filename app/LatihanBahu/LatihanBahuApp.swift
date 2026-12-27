import SwiftUI

@main
struct LatihanBahuApp: App {
    private let watch = WatchLink(store: ReceivedStore(), diary: TrainingDiary(storage: JSONFiles()))

    var body: some Scene {
        WindowGroup {
            ReceivedView(watch: watch)
        }
    }
}
