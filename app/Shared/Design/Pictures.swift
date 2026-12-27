import SwiftUI

/// The anatomy pictures. Each has the working muscle as a second layer.
enum Picture: Equatable {
    case exercise(Exercise), torso, plainTorso, armLevel, armLow, armGhost

    var base: ImageResource {
        switch self {
        case .exercise(.forwardElevation): .forwardElevation
        case .exercise(.externalRotation): .externalRotation
        case .exercise(.trapeziusRow): .trapeziusRow
        case .torso: .torso
        case .plainTorso: .torsoPlain
        case .armLevel: .armLevel
        case .armLow: .armLow
        case .armGhost: .armGhost
        }
    }

    var muscle: ImageResource? {
        switch self {
        case .exercise(.forwardElevation): .forwardElevationMuscle
        case .exercise(.externalRotation): .externalRotationMuscle
        case .exercise(.trapeziusRow): .trapeziusRowMuscle
        case .torso: .torsoMuscle
        case .armLevel: .armLevelMuscle
        case .armLow: .armLowMuscle
        case .plainTorso, .armGhost: nil
        }
    }
}

struct ShoulderPicture: View {
    let picture: Picture
    /// The pictures show the right side.
    var side = Side.right
    var isHighlighted = true
    @State private var isLit = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {      // each image is hidden itself, because watchOS still reads them inside a hidden stack
            Image(picture.base).resizable().scaledToFit().accessibilityHidden(true)
            if let muscle = picture.muscle {
                Image(muscle).resizable().scaledToFit().accessibilityHidden(true)
                    .opacity(isHighlighted && (isLit || reduceMotion) ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.7), value: isLit)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: isHighlighted)
            }
        }
        .scaleEffect(x: side == .right ? 1 : -1)
        .onAppear { isLit = true }
        .accessibilityHidden(true)   // decoration: the exercise is always named next to it
    }
}

/// Small square that shows where an exercise works.
struct ExerciseThumbnail: View {
    let exercise: Exercise
    var side = Side.right
    var size = CGFloat(56).scaled

    var body: some View {
        ShoulderPicture(picture: .exercise(exercise), side: side)
            .frame(width: size * 1.9, height: size * 2.1)
            .offset(x: focus.x * size * (side == .right ? 1 : -1), y: focus.y * size)
            .frame(width: size, height: size)
            .background(.white)
            .clipShape(.rect(cornerRadius: size * 0.32))
    }

    /// Moves the working muscle to the middle, in thumbnail sizes.
    private var focus: CGPoint {
        switch exercise {
        case .forwardElevation: CGPoint(x: 0.42, y: 0.1)
        case .externalRotation: CGPoint(x: -0.12, y: 0.12)
        case .trapeziusRow: CGPoint(x: -0.12, y: -0.08)
        }
    }
}

/// Soft pink light behind a picture.
struct Glow: View {
    var center = UnitPoint(x: 0.25, y: 0.3)

    var body: some View {
        GeometryReader { space in
            RadialGradient(colors: [.glow, .glow.opacity(0.45), .glow.opacity(0)], center: center, startRadius: 0,
                           endRadius: max(space.size.width, space.size.height) * 0.6)
        }
        .accessibilityHidden(true)
    }
}
