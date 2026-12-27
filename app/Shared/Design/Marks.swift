import SwiftUI

/// Result of a set as a small round sign. The text next to it says the same.
struct OutcomeBadge: View {
    let outcome: WorkoutSet.Outcome
    var size = CGFloat(26).scaled

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.45, weight: .bold))
            .foregroundStyle(outcome == .different ? .white : .ink)
            .frame(width: size, height: size)
            .background(background, in: .circle)
            .accessibilityElement(children: .ignore)     // the checkmark symbol would add "selected"
            .accessibilityLabel(label)
    }

    private var symbol: String {
        switch outcome {
        case .similar: "checkmark"
        case .different: "notequal"
        case .noReference, .countedOnly: "number"
        }
    }

    private var background: Color {
        switch outcome {
        case .similar: .glow
        case .different: .ink
        case .noReference, .countedOnly: .quiet
        }
    }

    private var label: String {
        switch outcome {
        case .similar: "Mirip acuan"
        case .different: "Berbeda dari acuan"
        case .noReference: "Belum ada acuan"
        case .countedOnly: "Hanya dihitung"
        }
    }
}

/// A check mark with six bits of confetti.
struct DoneMark: View {
    var size = CGFloat(64).scaled
    @State private var isShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Confetti(spread: size * 1.25)
            Image(systemName: "checkmark")
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(.action, in: .circle)
                .scaleEffect(isShown || reduceMotion ? 1 : 0.3)
                .animation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.4), value: isShown)
                .accessibilityHidden(true)
        }
        .onAppear { isShown = true }
        .accessibilityHidden(true)
    }
}

struct Confetti: View {
    /// Distance from the middle to the furthest piece.
    let spread: CGFloat
    @State private var isOut = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(Piece.all) { piece in
                Capsule().fill(piece.color)
                    .frame(width: CGFloat(7).scaled, height: CGFloat(piece.isLong ? 14 : 7).scaled)
                    .rotationEffect(.degrees(piece.angle))
                    .offset(x: piece.x * spread * (isOut || reduceMotion ? 1 : 0.3), y: piece.y * spread * (isOut || reduceMotion ? 1 : 0.3))
                    .opacity(isOut || reduceMotion ? 1 : 0)
            }
        }
        .onAppear { withAnimation(.spring(duration: 0.8, bounce: 0.35)) { isOut = true } }
        .accessibilityHidden(true)
    }

    private struct Piece: Identifiable {
        let id: Int, x: CGFloat, y: CGFloat, isLong: Bool, angle: Double, color: Color

        static let all = [
            Piece(id: 0, x: -0.95, y: -0.15, isLong: true, angle: -20, color: .action),
            Piece(id: 1, x: 0.93, y: -0.05, isLong: true, angle: 25, color: .glow),
            Piece(id: 2, x: -0.78, y: 0.38, isLong: false, angle: 0, color: .ink),
            Piece(id: 3, x: 0.83, y: 0.45, isLong: false, angle: 0, color: .action),
            Piece(id: 4, x: -0.58, y: -0.41, isLong: false, angle: 0, color: .glow),
            Piece(id: 5, x: 0.62, y: -0.44, isLong: true, angle: -35, color: .ink),
        ]
    }
}
