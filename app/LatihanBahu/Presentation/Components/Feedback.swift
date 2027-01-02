import UIKit

/// A tap to feel when something was saved, changed or erased.
@MainActor
enum Feedback {
    static func saved() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}
