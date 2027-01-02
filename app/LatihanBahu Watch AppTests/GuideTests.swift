import Testing
import UIKit
@testable import LatihanBahu_Watch_App

struct GuideTests {
    /// The Watch has its own pictures, and Xcode says nothing when it cannot use one.
    @MainActor @Test(arguments: Exercise.allCases) func everyFrameHasAPicture(_ exercise: Exercise) {
        for index in exercise.guidePoints.indices { #expect(UIImage(named: exercise.guideFrame(index)) != nil, "\(exercise) \(index)") }
    }
}
