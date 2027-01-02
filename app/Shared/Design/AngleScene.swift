import SwiftUI

/// Where the picture of an exercise stands on the screen, and where an angle points in it. Mirrored for the left arm.
struct ArmPlace {
    let movement: Movement
    /// The square of the picture for the right arm.
    let square: CGRect
    /// Of the whole scene, to mirror it.
    let width: CGFloat

    /// The joint that the arm turns about.
    var pivot: CGPoint { place(joint(movement.exercise.guidePoints[0])) }

    /// The direction on the screen for an angle as the Watch measures it. Past the ends of the guide it goes on at the same pace.
    func point(_ degrees: Double, radius: CGFloat) -> CGPoint {
        let points = movement.exercise.guidePoints, guide = movement.exercise.guide
        let progress = (degrees - guide.measuredStart) / (guide.measuredEnd - guide.measuredStart)
        let directions = points.map { atan2($0.hand.y - joint($0).y, $0.hand.x - joint($0).x) }
        let direction = (0...1).contains(progress)
            ? directions[Int((progress * Double(points.count - 1)).rounded())]
            : directions[0] + (directions[directions.count - 1] - directions[0]) * progress
        let centre = pivot, x = cos(direction) * radius
        return CGPoint(x: centre.x + (movement.side == .right ? x : -x), y: centre.y + sin(direction) * radius)
    }

    private func joint(_ points: (shoulder: CGPoint, elbow: CGPoint, hand: CGPoint)) -> CGPoint {
        movement.exercise == .externalRotation ? points.elbow : points.shoulder
    }

    private func place(_ unit: CGPoint) -> CGPoint {
        let x = square.minX + unit.x * square.width
        return CGPoint(x: movement.side == .right ? x : width - x, y: square.minY + unit.y * square.height)
    }
}

/// The part that the arm passes between two angles.
struct ArmWedge: Shape {
    let movement: Movement
    let from: Double
    let to: Double
    /// In squares.
    var radius = 2.0
    let square: (CGSize) -> CGRect

    func path(in rect: CGRect) -> Path {
        guard to > from else { return Path() }
        let square = square(rect.size), place = ArmPlace(movement: movement, square: square, width: rect.width)
        return Path {
            $0.move(to: place.pivot)
            for degrees in Array(stride(from: from, to: to, by: 2)) + [to] { $0.addLine(to: place.point(degrees, radius: radius * square.width)) }
            $0.closeSubpath()
        }
    }
}

/// A dotted line from the joint through the target.
struct TargetLine: View {
    let movement: Movement
    let target: Double
    var radius = 2.0
    let square: (CGSize) -> CGRect

    var body: some View {
        Canvas { context, size in
            let square = square(size), place = ArmPlace(movement: movement, square: square, width: size.width)
            let line = Path { $0.addLines([place.pivot, place.point(target, radius: radius * square.width)]) }
            context.stroke(line, with: .color(.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [0.1, 7]))
        }
        .accessibilityHidden(true)
    }
}

/// The exercise, moving by itself for as long as it is on the screen. With Reduce Motion it rests at the end.
struct LoopingShoulder: View {
    let movement: Movement
    @State private var clock = GuideClock()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GuideTimeline(clock: clock) { MovingShoulder(movement: movement, progress: $0.progress, showsPath: false) }
            .onAppear { if reduceMotion { clock.hold(1) } }
    }
}

/// The exercise with the way to the target, and how far the user's own arm is along it.
struct AngleScene: View {
    let movement: Movement
    /// The user's own angle. Nil while nothing is measured.
    var angle: Double?
    /// Nil while a reference is recorded: that will become the target.
    var target: Double?
    /// Keeps the arm of the picture at an angle instead of moving.
    var still: Double?
    var radius = 2.0
    var fill = Color.action
    let square: (CGSize) -> CGRect

    var body: some View {
        let guide = movement.exercise.guide
        ZStack {
            if let target {
                ArmWedge(movement: movement, from: guide.measuredStart, to: target, radius: radius, square: square).fill(.notice)
            }
            if let angle { ArmWedge(movement: movement, from: guide.measuredStart, to: angle, radius: radius, square: square).fill(fill) }
            if let target { TargetLine(movement: movement, target: target, radius: radius, square: square) }
            GeometryReader { space in
                let square = square(space.size)
                Group {
                    if let still {
                        MovingShoulder(movement: movement, progress: (still - guide.measuredStart) / (guide.measuredEnd - guide.measuredStart), showsPath: false)
                    } else {
                        LoopingShoulder(movement: movement)
                    }
                }
                .frame(width: square.width, height: square.height)
                .position(x: movement.side == .right ? square.midX : space.size.width - square.midX, y: square.midY)
            }
        }
        .accessibilityHidden(true)
    }
}
