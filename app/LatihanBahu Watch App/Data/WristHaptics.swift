import WatchKit

struct WristHaptics: Haptics {
    func success() { WKInterfaceDevice.current().play(.success) }
    func reachedTarget() { WKInterfaceDevice.current().play(.click) }
}
