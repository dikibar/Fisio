import SwiftUI

/// The screen while the arm moves: the exercise moves by itself as an example, and the coloured part and the number are
/// the user's own arm.
struct MovingScreen<Actions: View>: View {
    let flow: WorkoutFlow
    let movement: Movement
    let title: String
    /// Above the number: the target, or how many reps a reference still needs.
    let goal: String
    var target: Double?
    /// Leaves room for a button below the number.
    var isLifted = false
    @ViewBuilder let actions: Actions

    var body: some View {
        let exercise = movement.exercise, angle = flow.live.angle
        let start = exercise.guide.measuredStart
        Button(action: flow.askToEnd) {
            ZStack {
                Color.white
                AngleScene(movement: movement, angle: angle, target: target, square: exercise.watchSquare)
                reading(.ink, goal: isThere ? .action : .ink).mask {
                    Rectangle().overlay {
                        if exercise != .trapeziusRow { ArmWedge(movement: movement, from: start, to: angle, square: exercise.watchSquare).blendMode(.destinationOut) }
                    }
                    .compositingGroup()
                }
                if exercise != .trapeziusRow {      // the same words in white, only where the coloured part is behind them
                    reading(.white, goal: .white).mask { ArmWedge(movement: movement, from: start, to: angle, square: exercise.watchSquare) }
                }
                TopFade()
                if isGoalOnTop, !isThere {
                    GeometryReader { space in
                        Text(goal).font(.app(15, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink).dynamicTypeSize(...DynamicTypeSize.xLarge)
                            .shadow(color: .white, radius: 2).padding(.horizontal, 14)
                            .frame(width: space.size.width, height: space.size.width * 0.34, alignment: movement.side == .right ? .bottomTrailing : .bottomLeading)
                    }
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). Lenganmu di \(exercise.angleText(angle)) \(exercise.angleSide(angle) ?? ""). \(goal)")
        .accessibilityHint("Ketuk untuk berhenti")
        .accessibilityAddTraits([.isButton, .updatesFrequently])
        .overlay(alignment: .bottom) { HStack(spacing: 6) { actions }.padding(.horizontal, 10).padding(.bottom, 10).ignoresSafeArea(edges: .bottom) }
        .overlay { TopLine(title: title, back: nil, howTo: nil, isBelowClock: exercise == .trapeziusRow).accessibilityHidden(true) }
        .toolbarColorScheme(.light, for: .navigationBar)
    }

    private var isThere: Bool { target != nil && flow.isAtTarget }
    /// A raised arm ends near the top, so its target stands there, at the line.
    private var isGoalOnTop: Bool { target != nil && movement.exercise == .forwardElevation }

    @ViewBuilder private func reading(_ color: Color, goal goalColor: Color) -> some View {
        let exercise = movement.exercise, angle = flow.live.angle, isRight = movement.side == .right
        let number = Text(exercise.angleText(angle)).font(.app(CGFloat(isLifted ? 40 : 66).scaled, .semibold, relativeTo: .largeTitle))
            .monospacedDigit().padding(.vertical, isLifted ? -3 : -8)
        let words = VStack(alignment: isRight && exercise != .trapeziusRow ? .trailing : .leading, spacing: 0) {
            if let side = exercise.angleSide(angle) { Text(side).font(.app(15, .semibold, relativeTo: .subheadline)) }
            if !isGoalOnTop || isThere {
                Text(isGoalOnTop ? "Target" : goal).font(.app(15, .semibold, relativeTo: .subheadline)).foregroundStyle(goalColor)
            }
            if exercise != .trapeziusRow { number }
            if flow.live.count == 0 { Text("Ketuk untuk berhenti").font(.app(13, relativeTo: .caption)) }      // later the way is known
        }
        Group {
            if exercise == .trapeziusRow {      // the arm goes down here, so the words get a strip of their own
                HStack(spacing: 8) {
                    number
                    words.frame(maxWidth: .infinity, alignment: .leading)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.top, 6)
            } else {
                words.frame(maxWidth: .infinity, alignment: isRight ? .trailing : .leading)
            }
        }
        .foregroundStyle(color)
        // Keeps the words apart from the arm that moves behind them.
        .shadow(color: color == .white ? .action : .white, radius: 2).shadow(color: color == .white ? .action : .white, radius: 4)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)      // part of the picture; VoiceOver reads the same
        .padding(.horizontal, 14).padding(.bottom, isLifted ? 72 : 12)
        .background { if exercise == .trapeziusRow { Color.white } }
        .frame(maxHeight: .infinity, alignment: .bottom)
    }
}

/// Keeps the title and the clock readable above the neck.
struct TopFade: View {
    var body: some View {
        LinearGradient(colors: [.white.opacity(0.85), .white.opacity(0)], startPoint: .top, endPoint: .bottom)
            .frame(height: CGFloat(62).scaled).frame(maxHeight: .infinity, alignment: .top)
    }
}

extension Exercise {
    /// Brings the joint to the side of the screen, so that the way of the arm fills the rest.
    func watchSquare(_ screen: CGSize) -> CGRect {
        let w = screen.width
        return switch self {
        case .forwardElevation: CGRect(x: -0.286 * w, y: -0.07 * w, width: 1.356 * w, height: 1.356 * w)
        case .externalRotation: CGRect(x: -0.42 * w, y: -0.137 * w, width: 1.442 * w, height: 1.442 * w)
        case .trapeziusRow: CGRect(x: -0.155 * w, y: -0.116 * w, width: 1.038 * w, height: 1.038 * w)
        }
    }
}
