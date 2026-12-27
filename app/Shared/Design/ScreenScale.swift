import SwiftUI
#if os(watchOS)
import WatchKit
#endif

/// The Watch screens are drawn for 46 mm. Smaller Watches get smaller type and pictures; the iPhone stays as drawn.
enum ScreenScale {
    static let factor: CGFloat = {
        #if os(watchOS)
        min(1, max(0.82, WKInterfaceDevice.current().screenBounds.width / 200))
        #else
        1
        #endif
    }()
}

extension CGFloat {
    var scaled: CGFloat { self * ScreenScale.factor }
}
