import SwiftUI

/// The arm in the reference position. `isLower` adds the arm of a set that did not reach it.
struct ArmScene: View {
    var side = Side.right
    var isLower = false
    var showsLabels = false
    private let shoulder = CGPoint(x: 70, y: 267), hand = CGPoint(x: 318, y: 267)

    var body: some View {
        ZStack {
            if isLower {
                PlacedPicture(picture: .armGhost, side: side, rect: arm).opacity(0.5)
                PlacedPicture(picture: .armLow, side: side, rect: arm)
            } else {
                PlacedPicture(picture: .armLevel, side: side, rect: arm)
            }
            GeometryReader { space in
                let k = space.size.width / 393
                ZStack {
                    ArcTicks(centre: shoulder, radius: hand.x - shoulder.x).stroke(.ink, lineWidth: 2)
                    Path { $0.move(to: shoulder); $0.addLine(to: hand) }.stroke(.ink, lineWidth: 2)
                    if isLower { Path { $0.move(to: shoulder); $0.addLine(to: low) }.stroke(.action, lineWidth: 3) }
                    JointDot().position(shoulder)
                    if !isLower { JointDot().position(hand) } else { JointDot(color: .action).position(low) }
                }
                .frame(width: 393, height: space.size.height / k)
                .scaleEffect(k, anchor: .topLeading)
            }
            .scaleEffect(x: side == .right ? 1 : -1)
        }
        .accessibilityHidden(true)
    }

    private let arm = CGRect(x: -72, y: 98, width: 500, height: 360)
    private var low: CGPoint { CGPoint(x: 295, y: 373) }
}

private struct ArcTicks: Shape {
    let centre: CGPoint
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        Path { path in
            for i in 1..<21 {
                let angle = CGFloat(i) * 2.6 * .pi / 180, length: CGFloat = i % 5 == 0 ? 7 : 3.5
                path.move(to: point(angle, radius - length))
                path.addLine(to: point(angle, radius + length))
            }
        }
    }

    private func point(_ angle: CGFloat, _ r: CGFloat) -> CGPoint {
        CGPoint(x: centre.x + r * cos(angle), y: centre.y + r * sin(angle))
    }
}

struct JointDot: View {
    var color = Color.ink

    var body: some View {
        Circle().strokeBorder(color, lineWidth: 6).frame(width: 20, height: 20)
            .padding(5).background(.white, in: .circle)
            .padding(8).background(.white.opacity(0.4), in: .circle)
            .accessibilityHidden(true)
    }
}
