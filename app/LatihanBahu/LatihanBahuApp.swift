import SwiftUI

@main
struct LatihanBahuApp: App {
    private let watch = WatchLink(store: ReceivedStore())

    var body: some Scene {
        WindowGroup {
            ReceivedView(watch: watch)
        }
    }
}
