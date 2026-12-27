import SwiftUI

/// One segment per planned rep. Reps beyond the target are drawn outside the ring.
struct RepRing: View {
    let count: Int
    let target: Int
    var width: CGFloat = 15
    /// For the lowered wrist: thin lines on black.
    var isDimmed = false

    var body: some View {
        GeometryReader { space in
            let extra = max(0, count - target)
            let outside = extra > 0 ? width * 1.3 : 0
            let diameter = min(space.size.width, space.size.height) - width - 2 * outside
            ZStack {
                ForEach(0..<max(target, 1), id: \.self) { i in
                    RingSegment(index: i, of: target, diameter: diameter, width: width, isDone: i < count, isDimmed: isDimmed)
                }
                ForEach(0..<min(extra, target), id: \.self) { i in
                    RingSegment(index: i, of: target, diameter: diameter + 2 * outside, width: width, isDone: true, isDimmed: isDimmed)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

private struct RingSegment: View {
    let index: Int
    let of: Int
    let diameter: CGFloat
    let width: CGFloat
    let isDone: Bool
    let isDimmed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let slot = 1 / CGFloat(max(of, 1)), length = .pi * diameter * slot
        let line = isDimmed ? 5 : min(width, length * 0.42)
        let drawn = slot * max(0.7 - line / length, 0.01)    // the round ends add one line width
        let start = CGFloat(index) * slot + (slot - drawn) / 2
        ZStack {
            Circle().trim(from: start, to: start + drawn)
                .stroke(isDimmed ? Color.glow.opacity(0.28) : .notice, style: StrokeStyle(lineWidth: line, lineCap: .round))
            Circle().trim(from: start, to: start + (isDone ? drawn : 0))
                .stroke(isDimmed ? Color.glow.opacity(0.75) : .action, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .opacity(isDone ? 1 : 0)
                .animation(reduceMotion ? nil : .smooth(duration: 0.23), value: isDone)
        }
        .rotationEffect(.degrees(-90))
        .frame(width: max(diameter, 0), height: max(diameter, 0))
    }
}

/// Three seconds, one segment less each second.
struct CountdownMark: View {
    let left: Int
    var total = 3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(0..<total, id: \.self) { i in
                Circle().trim(from: (CGFloat(i) + 0.03) / CGFloat(total), to: (CGFloat(i) + 0.97) / CGFloat(total))
                    .stroke(.glow, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .opacity(i < left ? 1 : 0.2)
            }
            .padding(3)
            Circle().fill(.action).padding(12)
            Text(left, format: .number)
                .font(.app(64, .semibold, relativeTo: .largeTitle))
                .foregroundStyle(.white)
                .contentTransition(.numericText(countsDown: true))
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: left)
    }
}
