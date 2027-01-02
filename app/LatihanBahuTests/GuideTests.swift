import Foundation
import Testing
import UIKit
@testable import LatihanBahu

struct GuideTests {
    @MainActor @Test(arguments: Exercise.allCases) func everyFrameHasAPicture(_ exercise: Exercise) {
        #expect(exercise.guidePoints.count == 37)
        for index in exercise.guidePoints.indices { #expect(UIImage(named: exercise.guideFrame(index)) != nil, "\(exercise) \(index)") }
    }

    /// The text must say what the picture shows. Seen from the side, the drawn angle can be read from the points.
    @Test func drawnAngleIsTheWrittenAngle() throws {
        for (place, text) in [(0, "0°"), (18, "45°"), (36, "90°")] {
            let joints = GuidePoints.forwardElevation[place]
            let drawn = atan2(joints.hand.x - joints.shoulder.x, joints.hand.y - joints.shoulder.y) * 180 / .pi
            #expect(abs(drawn - Double(place) * 2.5) < 4, "\(place)")
            #expect(Exercise.forwardElevation.guide.angleText(at: Double(place) / 36) == text)
        }
    }

    @Test func angleSaysWhichSideOfTheBody() {
        let guide = Exercise.trapeziusRow.guide
        #expect(guide.angleText(at: 0) == "35°" && guide.angleNote(at: 0) == "di depan badan")
        #expect(guide.angleText(at: 1) == "25°" && guide.angleNote(at: 1) == "di belakang badan")
        #expect(Exercise.externalRotation.guide.angleNote(at: 0.5) == "dari 45°")
    }

    @Test func loopGoesOutHoldsAndComesBack() {
        #expect(GuideMoment(seconds: -1) == GuideMoment(seconds: 0))
        #expect(GuideMoment(seconds: 0).phase == .ready)
        #expect(abs(GuideMoment(seconds: 1.8).progress - 0.5) < 0.001)
        #expect(GuideMoment(seconds: 3).phase == .hold && GuideMoment(seconds: 3).progress == 1)
        #expect(GuideMoment(seconds: 5.3).phase == .back)
        #expect(GuideMoment(seconds: GuideMoment.duration).progress == 0)
    }

    @Test(arguments: [0, 0.01, 0.3, 0.5, 0.99, 1]) func chosenPositionIsKept(_ progress: Double) {
        var clock = GuideClock()
        clock.hold(progress)
        #expect(!clock.isPlaying)
        #expect(abs(clock.moment(at: .now + 60).progress - progress) < 0.001)
    }

    @Test func pauseKeepsThePositionAndPlayGoesOn() {
        var clock = GuideClock()
        let now = Date.now
        clock.toggle(at: now + 2)
        let paused = clock.seconds(at: now + 50)
        #expect(abs(paused - 2) < 0.1)
        clock.toggle(at: now + 60)
        #expect(abs(clock.seconds(at: now + 61) - paused - 1) < 0.001)
    }
}
