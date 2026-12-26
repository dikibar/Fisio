import SwiftUI

@main
struct LatihanBahu_Watch_AppApp: App {
    private let store: RecordingStore
    private let session: RecordingSession
    private let phone: PhoneLink

    /// The only place where the parts are connected.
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

    var body: some Scene {
        WindowGroup {
            RecordView(session: session, store: store, phone: phone)
        }
    }
}
