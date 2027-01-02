import SwiftUI

/// One fold per rep, as high as the rep was large. Pale folds are reps still to come.
struct Ribbon: View {
    let heights: [Double]
    /// Folds in total. More than `heights.count` shows what is still missing.
    var total = 0
    /// Draws folds below the reference dark, with the reference height behind them.
    var judged = Method.judgesSingleReps
    /// Which folds are dark, instead of judging the heights.
    var dark: [Bool]?
    /// Lets the folds stand up one after another. Live counting adds them one by one instead.
    var staggered = false
    var showsBase = true

    private var folds: [Fold] {
        (0..<max(total, heights.count, 1)).map { i in
            guard i < heights.count else { return Fold(id: i, height: 1, look: .pale) }
            return Fold(id: i, height: min(max(heights[i], 0.15), 1.25), look: dark?[i] ?? (judged && heights[i] < Method.shortRep) ? .short : .full)
        }
    }

    var body: some View {
        let folds = folds, tallest = max(1, folds.map(\.height).max() ?? 1)
        ZStack(alignment: .bottom) {
            if showsBase {
                Rectangle().fill(.glow).frame(height: 3)
            }
            ZStack(alignment: .bottom) {
                ForEach(folds) { fold in
                    FoldView(fold: fold, count: folds.count, tallest: tallest, showsReference: dark == nil,
                             delay: staggered && fold.look != .pale ? Double(fold.id) * 0.07 : 0)
                        .id("\(fold.id)\(fold.look == .pale)")   // a rep that arrives is a new fold, so it stands up
                }
            }
        }
        .accessibilityHidden(true)   // the count and the result are always next to it as text
    }
}

/// One fold per rep, as high as its furthest angle, under a dotted line at the target. Dark ones stayed before it.
struct AngleRibbon: View {
    let set: WorkoutSet

    var body: some View {
        if let angles = set.angles, let target = set.targetAngle {
            let heights = angles.map { $0 / target }, line = 1 / max(1, min(heights.max() ?? 1, 1.25))
            Ribbon(heights: heights, dark: angles.map { !set.reaches($0) }, staggered: true, showsBase: false)
                .overlay {
                    GeometryReader { space in
                        Path { $0.addLines([CGPoint(x: 0, y: space.size.height * (1 - line)), CGPoint(x: space.size.width, y: space.size.height * (1 - line))]) }
                            .stroke(.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [0.1, 6]))
                    }
                }
                .accessibilityHidden(true)
        }
    }
}

private struct Fold: Identifiable {
    enum Look { case full, short, pale }
    let id: Int
    let height: Double
    let look: Look
}

private struct FoldView: View {
    let fold: Fold
    let count: Int
    let tallest: Double
    let showsReference: Bool
    let delay: Double
    @State private var isUp = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if fold.look == .short, showsReference {
                FoldShape(index: fold.id, count: count, height: 1 / tallest, isFront: true).fill(.notice)
                FoldShape(index: fold.id, count: count, height: 1 / tallest, isFront: false).fill(.notice)
            }
            Group {
                FoldShape(index: fold.id, count: count, height: fold.height / tallest, isFront: false).fill(back)
                FoldShape(index: fold.id, count: count, height: fold.height / tallest, isFront: true).fill(front)
            }
            .scaleEffect(y: isUp || reduceMotion || fold.look == .pale ? 1 : 0.02, anchor: .bottom)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.3, bounce: 0.3).delay(delay)) { isUp = true }
        }
    }

    private var front: AnyShapeStyle {
        switch fold.look {
        case .full: Self.gradient(0xEE5C97, 0xD62A6F, 0xB51C59)
        case .short: Self.gradient(0x5A4250, 0x38232E, 0x24131C)
        case .pale: AnyShapeStyle(Color.glow.opacity(0.65))
        }
    }

    private var back: AnyShapeStyle {
        switch fold.look {
        case .full: Self.gradient(0xF48DB4, 0xFFB6D0, 0xFFC9DC)
        case .short: Self.gradient(0x7D6874, 0xA08B97, 0xB9A8B1)
        case .pale: AnyShapeStyle(Color.notice)
        }
    }

    private static func gradient(_ colors: UInt32...) -> AnyShapeStyle {
        AnyShapeStyle(LinearGradient(colors: colors.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom))
    }
}

/// A leaning band. The front one rises to the right, the back one comes down behind it.
private struct FoldShape: Shape {
    let index: Int
    let count: Int
    let height: Double
    let isFront: Bool

    func path(in rect: CGRect) -> Path {
        let t = rect.width / CGFloat(2 * count + 1)       // each rep is two bands wide, the last one leans one further
        let x = rect.minX + CGFloat(2 * index) * t, top = rect.maxY - rect.height * height, base = rect.maxY
        let corners = isFront
            ? [CGPoint(x: x, y: base), CGPoint(x: x + t, y: top), CGPoint(x: x + 2 * t, y: top), CGPoint(x: x + t, y: base)]
            : [CGPoint(x: x + t, y: top), CGPoint(x: x + 2 * t, y: top), CGPoint(x: x + 3 * t, y: base), CGPoint(x: x + 2 * t, y: base)]
        return Path { $0.addLines(corners); $0.closeSubpath() }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

#Preview {
    VStack(spacing: 24) {
        Ribbon(heights: [1, 0.97, 1, 0.98, 1, 0.7, 0.6], judged: true, staggered: true).frame(height: 60)
        Ribbon(heights: [1, 0.97, 1], total: 8).frame(height: 60)
    }
}
