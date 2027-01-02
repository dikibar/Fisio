import SwiftUI

/// The anatomy model at one moment of an exercise, with the path of the hand. The frames come from design/guide.
struct MovingShoulder: View {
    let movement: Movement
    /// 0 is the start of the movement, 1 the end.
    let progress: Double
    var showsPath = true

    var body: some View {
        let exercise = movement.exercise, points = exercise.guidePoints
        let frame = min(points.count - 1, max(0, Int((progress * Double(points.count - 1)).rounded())))
        Image(exercise.guideFrame(frame)).resizable().scaledToFit()
            .mask {      // the body and the band run out of the frame; a raised arm does not
                let edge = exercise == .forwardElevation ? 0 : 0.07
                LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: edge),
                                       .init(color: .black, location: 1 - edge), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing)
            }
            .overlay { if showsPath { HandPath(points: points, frame: frame) } }
            .scaleEffect(x: movement.side == .right ? 1 : -1)      // the frames show the right side
            .accessibilityHidden(true)
    }
}

/// Redraws its content while the clock runs. It rests when the app is not in front or the Watch screen is dimmed.
struct GuideTimeline<Content: View>: View {
    let clock: GuideClock
    @ViewBuilder let content: (GuideMoment) -> Content
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var isDimmed

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: !clock.isPlaying || scenePhase == .background || isDimmed)) { context in
            content(clock.moment(at: context.date))
        }
    }
}

nonisolated extension Exercise {
    var guidePoints: [(shoulder: CGPoint, elbow: CGPoint, hand: CGPoint)] {
        switch self {
        case .forwardElevation: GuidePoints.forwardElevation
        case .externalRotation: GuidePoints.externalRotation
        case .trapeziusRow: GuidePoints.trapeziusRow
        }
    }

    func guideFrame(_ index: Int) -> String {
        let name = switch self {
        case .forwardElevation: "forwardElevation"
        case .externalRotation: "externalRotation"
        case .trapeziusRow: "trapeziusRow"
        }
        return name + (index < 10 ? "0" : "") + "\(index)"
    }
}

/// The way the hand goes: pale ahead, strong behind it, and a ring where it ends.
private struct HandPath: View {
    let points: [(shoulder: CGPoint, elbow: CGPoint, hand: CGPoint)]
    let frame: Int

    var body: some View {
        Canvas { context, size in
            let hands = points.map { CGPoint(x: $0.hand.x * size.width, y: $0.hand.y * size.height) }
            let width = max(2.5, size.width / 130), ring = width * 3.2
            func line(_ part: ArraySlice<CGPoint>) -> Path { Path { $0.addLines(Array(part)) } }
            func circle(_ centre: CGPoint, _ radius: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2))
            }
            context.stroke(line(hands[...]), with: .color(.ink.opacity(0.35)),
                           style: StrokeStyle(lineWidth: width, lineCap: .round, dash: [0.1, width * 2.4]))
            context.stroke(line(hands[...frame]), with: .color(.ink), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            context.stroke(circle(hands[hands.count - 1], ring), with: .color(.ink), lineWidth: width * 0.8)
            context.fill(circle(hands[frame], ring * 0.72), with: .color(.white))
            context.fill(circle(hands[frame], ring * 0.5), with: .color(.action))
        }
    }
}
