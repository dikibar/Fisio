import WatchKit

struct WristHaptics: Haptics {
    func success() { WKInterfaceDevice.current().play(.success) }
}
