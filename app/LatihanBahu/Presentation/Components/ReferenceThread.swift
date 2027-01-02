import SwiftUI

/// The reference as a straight line, and the sets as a ribbon along it. The further a set is from the reference, the
/// wider the ribbon swings; outside the lane the set is different. Sets without a distance have no place on it.
struct ReferenceThread: View {
    struct Stop: Identifiable {
        let set: WorkoutSet
        let x: CGFloat
        var id: UUID { self.set.id }
    }

    let stops: [Stop]
    var highlighted: Set<UUID> = []
    @State private var isDrawn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How far the edge of the lane is from the line, as a share of the height.
    static let lane = 0.27

    /// Spreads sets evenly over a width.
    static func evenly(_ sets: [WorkoutSet], width: CGFloat) -> [Stop] {
        let step = width / CGFloat(max(sets.count, 1))
        return sets.enumerated().map { Stop(set: $1, x: step * (CGFloat($0) + 0.5)) }
    }

    var body: some View {
        Canvas { context, size in
            let knots = knots(size), middle = size.height / 2
            context.stroke(Path { $0.move(to: CGPoint(x: 0, y: middle)); $0.addLine(to: CGPoint(x: size.width, y: middle)) },
                           with: .color(.ink.opacity(0.5)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            drawNewReferences(context, size)
            drawRibbon(context, [CGPoint(x: 0, y: middle)] + knots.map(\.point), thickness: max(9, size.height * 0.055))
            for knot in knots { drawBead(context, knot.point, knot.stop.set, size) }
        }
        .mask(alignment: .leading) { Rectangle().scaleEffect(x: isDrawn || reduceMotion ? 1 : 0, anchor: .leading) }
        .background { Lane() }
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { isDrawn = true } }
        .accessibilityHidden(true)      // the results are next to it as text
    }

    private func knots(_ size: CGSize) -> [(stop: Stop, point: CGPoint)] {
        var side = -1.0
        return stops.compactMap { stop in
            guard let deviation = stop.set.deviation else { return nil }
            // Outside the lane a large distance is drawn shorter, so the ribbon stays in the picture.
            let swing = deviation <= 1 ? deviation : 1 + 0.55 * min(1, 0.3 + (deviation - 1) / 4)
            defer { side.negate() }
            return (stop, CGPoint(x: stop.x, y: size.height / 2 + side * swing * size.height * Self.lane))
        }
    }

    private func drawRibbon(_ context: GraphicsContext, _ points: [CGPoint], thickness: CGFloat) {
        // The way down is the pale back of the ribbon; it lies below the way up.
        let pieces = zip(points, points.dropFirst()).map { (from: $0, to: $1) }
        for isBack in [true, false] {
            for piece in pieces where (piece.to.y - piece.from.y > thickness) == isBack {
                let reach = (piece.to.x - piece.from.x) / 2      // level at every set, so the pieces join
                let path = Path {
                    $0.move(to: piece.from)
                    $0.addCurve(to: piece.to, control1: CGPoint(x: piece.from.x + reach, y: piece.from.y),
                                control2: CGPoint(x: piece.to.x - reach, y: piece.to.y))
                }
                context.stroke(path, with: .color(isBack ? .fold : .action), lineWidth: thickness)
            }
        }
    }

    private func drawBead(_ context: GraphicsContext, _ point: CGPoint, _ set: WorkoutSet, _ size: CGSize) {
        let isLit = highlighted.contains(set.id), radius = max(3.5, size.height * (isLit ? 0.04 : 0.024))
        let dot = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        context.fill(dot, with: .color(set.outcome == .similar ? .white : .ink))
        if isLit { context.stroke(dot, with: .color(.ink), lineWidth: 2.5) }
    }

    /// Distances on both sides of this mark belong to different references.
    private func drawNewReferences(_ context: GraphicsContext, _ size: CGSize) {
        let compared = stops.filter { $0.set.deviation != nil }
        for (a, b) in zip(compared, compared.dropFirst()) where a.set.referenceID != b.set.referenceID {
            let x = (a.x + b.x) / 2
            context.stroke(Path { $0.move(to: CGPoint(x: x, y: 0)); $0.addLine(to: CGPoint(x: x, y: size.height)) },
                           with: .color(.ink), style: StrokeStyle(lineWidth: 1.5, dash: [2, 5]))
        }
    }

    private struct Lane: View {
        var body: some View {
            GeometryReader { space in
                Rectangle().fill(.notice)
                    .frame(height: space.size.height * ReferenceThread.lane * 2)
                    .frame(maxHeight: .infinity)
            }
        }
    }
}
