import SwiftUI

/// Icon, two lines, and an optional check or chevron.
struct IconRow: View {
    enum Trailing { case none, done, chevron }

    let symbol: String
    let title: String
    let detail: String
    var trailing = Trailing.none
    var isFilled = false

    var body: some View {
        AdaptiveRow(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(isFilled ? .white : .ink)
                .frame(width: 48, height: 48)
                .background(isFilled ? .ink : .quiet, in: .circle)
                .accessibilityHidden(true)
            RowText(title: title, detail: detail)
            Spacer(minLength: 0)
            switch trailing {
            case .none: EmptyView()
            case .done:      // a plain check; the round sign means "mirip acuan"
                Image(systemName: "checkmark").font(.system(size: 18, weight: .bold)).foregroundStyle(.action)
                    .accessibilityElement(children: .ignore).accessibilityLabel("Selesai")
            case .chevron: Chevron()
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(.inkSoft).accessibilityHidden(true)
    }
}

struct RowText: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.app(17, .semibold)).foregroundStyle(.ink)
            Text(detail).font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Numbered instructions. The order matters.
struct StepsCard: View {
    struct Step: Identifiable {
        let id: Int
        let title: String
        let detail: String
    }

    private let steps: [Step]

    init(_ steps: (String, String)...) {
        self.steps = steps.enumerated().map { Step(id: $0 + 1, title: $1.0, detail: $1.1) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            ForEach(steps) { step in
                AdaptiveRow(spacing: 16) {
                    Text(step.id, format: .number).font(.app(17, .semibold)).foregroundStyle(.ink)
                        .frame(width: 48, height: 48).background(.quiet, in: .circle)
                    RowText(title: step.title, detail: step.detail)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(18)
        .card()
    }
}

/// Upright picture of an exercise for lists.
struct ExerciseTile: View {
    let movement: Movement
    private let size = CGSize(width: 76, height: 100)

    var body: some View {
        PlacedPicture(picture: .exercise(movement.exercise), side: movement.side, rect: rect, canvas: size.width)
            .frame(width: size.width, height: size.height)
            .background(.notice)
            .clipShape(.rect(cornerRadius: 24))
            .accessibilityHidden(true)
    }

    private var rect: CGRect {
        switch movement.exercise {
        case .forwardElevation: CGRect(x: 0, y: -12, width: 104, height: 113)
        case .externalRotation: CGRect(x: -22, y: -12, width: 112, height: 122)
        case .trapeziusRow: CGRect(x: -20, y: -10, width: 104, height: 113)
        }
    }
}

/// Wide card with the exercise picture on its right side.
struct ExerciseCard<Content: View>: View {
    let movement: Movement
    var isHighlighted = true
    var height: CGFloat = 172
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .topLeading)
            .background {
                ZStack {
                    Glow(center: UnitPoint(x: 1, y: 0)).opacity(0.6)
                    PlacedPicture(picture: .exercise(movement.exercise), side: movement.side, rect: rect, canvas: 345, isHighlighted: isHighlighted)
                        .opacity(textSize.isAccessibilitySize ? 0 : 1)
                    LinearGradient(stops: [.init(color: .white, location: 0.36), .init(color: .white.opacity(0), location: 0.62)],
                                   startPoint: .leading, endPoint: .trailing)
                }
            }
            .clipShape(.rect(cornerRadius: 32))
            .contentShape([.interaction, .accessibility], .rect(cornerRadius: 32))      // pictures reach outside the card
            .card()
    }

    private var rect: CGRect {
        // The left arm is mirrored, so its muscle has to be moved back to the right side of the card.
        let isRight = movement.side == .right
        return switch movement.exercise {
        case .forwardElevation: CGRect(x: isRight ? 92 : 0, y: -52, width: 350, height: 382)
        case .externalRotation: CGRect(x: isRight ? 24 : -160, y: -86, width: 400, height: 436)
        case .trapeziusRow: CGRect(x: isRight ? 34 : -130, y: -52, width: 380, height: 415)
        }
    }
}

struct OutcomeChip: View {
    let outcome: WorkoutSet.Outcome
    let text: String

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: outcome == .different ? "notequal" : outcome == .similar ? "checkmark" : "number")
                .font(.system(size: 13, weight: .bold)).accessibilityHidden(true)
            Text(text).font(.app(14, .semibold, relativeTo: .subheadline))
        }
        .foregroundStyle(outcome == .different ? .white : .ink)
        .padding(.horizontal, 13).padding(.vertical, 8)
        .background(outcome == .different ? .ink : outcome == .similar ? .glow : .quiet, in: .capsule)
    }
}

/// Minus and plus with a large tap area. VoiceOver adjusts the value by swiping up and down.
struct StepperButtons: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let label: String

    var body: some View {
        HStack(spacing: 8) {
            RoundStep(symbol: "minus", isEnabled: value > range.lowerBound) { value -= 1 }
            RoundStep(symbol: "plus", isEnabled: value < range.upperBound) { value += 1 }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + 1)
            case .decrement: value = max(range.lowerBound, value - 1)
            @unknown default: break
            }
        }
    }
}

struct RoundStep: View {
    let symbol: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(.ink)
                .frame(width: 56, height: 56).background(.quiet, in: .circle)
        }
        .buttonRepeatBehavior(.enabled)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
    }
}

struct NumberText: View {
    let value: Int
    var size: CGFloat = 80
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(value, format: .number).font(.app(size, .semibold, relativeTo: .largeTitle)).foregroundStyle(.ink)
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
            .contentTransition(.numericText(value: Double(value)))
            .animation(reduceMotion ? nil : .spring(duration: 0.26), value: value)
    }
}

/// Dark button with an arrow, for moving on.
struct ArrowLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .padding(.horizontal, 48)      // stays in the middle, clear of the arrow
            .frame(maxWidth: .infinity)
            .overlay(alignment: .trailing) {
                Image(systemName: "arrow.right").font(.system(size: 17, weight: .semibold))
                    .frame(width: 46, height: 46).background(.action, in: .circle)
                    .offset(x: -2)
                    .accessibilityHidden(true)
            }
    }
}

/// Dark bar with two lines that opens something.
struct DarkBar: View {
    let title: String
    let detail: String
    let symbol: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(17, .semibold))
                Text(detail).font(.app(14, relativeTo: .subheadline)).foregroundStyle(.notice)
            }
            Spacer()
            Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
                .frame(width: 48, height: 48).background(.action, in: .circle).accessibilityHidden(true)
        }
        .foregroundStyle(.white)
        .padding(.leading, 26).padding(.trailing, 12).padding(.vertical, 10)
        .background(.ink, in: .capsule)
        .accessibilityElement(children: .combine)
    }
}

/// Question at the bottom of the screen, as high as its content.
struct SheetCard<Content: View, Actions: View>: View {
    let title: String
    var detail = ""
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions
    @State private var height: CGFloat = 360

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                TitleBlock(title: title, detail: detail).padding(.bottom, 12)
                content
                actions
            }
            .padding(.horizontal, 24).padding(.top, 36).padding(.bottom, 12)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(height)])
        .presentationBackground(.white)
        .presentationCornerRadius(40)
    }
}
