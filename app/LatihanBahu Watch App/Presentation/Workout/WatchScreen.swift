import SwiftUI

/// The frame of every workout screen: a short title next to the clock, content, and up to two buttons at the bottom.
struct WatchScreen<Content: View, Actions: View>: View {
    var title = ""
    var back: (() -> Void)?
    /// Shown behind the content, on the side that is trained.
    var movement: Movement?
    var glows = false
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    var body: some View {
        VStack(spacing: 6) {
            // Large text or a small Watch scrolls instead of cutting words off.
            ViewThatFits(in: .vertical) {
                content.frame(maxHeight: .infinity, alignment: movement == nil ? .center : .bottom)
                ScrollView { content }
            }
            .frame(maxHeight: .infinity)
            HStack(spacing: 6) { actions }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
        .ignoresSafeArea(edges: .bottom)
        .foregroundStyle(.ink)
        .background {
            ZStack {
                Color.white
                if glows { Glow(center: .center) }
                if let movement { ShoulderBackdrop(movement: movement) }
            }
            .ignoresSafeArea()
        }
        .overlay { TopLine(title: title, back: back) }
        .toolbarColorScheme(.light, for: .navigationBar)   // a dark clock on the white screen
    }
}

/// Sits next to the system clock. A toolbar item would push the content down.
private struct TopLine: View {
    let title: String
    let back: (() -> Void)?

    var body: some View {
        GeometryReader { space in
            let height = space.safeAreaInsets.top
            Group {
                if let back {
                    Button("Kembali", systemImage: "chevron.left", action: back)
                        .labelStyle(.iconOnly).buttonStyle(.plain)
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 40, height: 40, alignment: .leading)
                        .contentShape(.rect)
                } else {
                    Text(title).font(.app(15)).foregroundStyle(.inkSoft)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)     // the clock next to it does not grow either
                }
            }
            .frame(height: height)
            .foregroundStyle(.ink)
            .padding(.leading, height * 0.45)
            .offset(y: -height * 0.67 - 12)      // the middle of the clock, measured on 40 to 49 mm
        }
    }
}

private struct ShoulderBackdrop: View {
    let movement: Movement

    var body: some View {
        GeometryReader { space in
            let isRight = movement.side == .right, w = space.size.width
            ZStack(alignment: .topLeading) {
                Glow(center: UnitPoint(x: isRight ? 0.2 : 0.8, y: 0.2))
                ShoulderPicture(picture: .exercise(movement.exercise), side: movement.side)
                    .frame(width: w * 1.06, height: w * 1.16)
                    .offset(x: isRight ? -w * 0.05 : -w * 0.01, y: movement.exercise == .forwardElevation ? space.size.height * 0.03 : -space.size.height * 0.1)
                    .mask {
                        LinearGradient(stops: [.init(color: .clear, location: 0.02), .init(color: .black, location: 0.2),   // keeps the clock readable
                                               .init(color: .black, location: 0.42), .init(color: .clear, location: 0.68)],
                                       startPoint: .top, endPoint: .bottom)
                    }
            }
        }
    }
}

/// A heading with one line below it.
struct Message: View {
    let title: String
    var detail = ""
    var alignment = HorizontalAlignment.leading
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(title).font(.app(19, .semibold, relativeTo: .headline)).foregroundStyle(.ink)
                .lineLimit(textSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(0.75)
            if !detail.isEmpty {
                Text(detail).font(.app(15, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
            }
        }
        .multilineTextAlignment(alignment == .leading ? .leading : .center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .center)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }
}

struct BigNumber: View {
    let value: Int
    var size: CGFloat = 72
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(value, format: .number)
            .font(.app(size, .semibold, relativeTo: .largeTitle))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(.numericText(value: Double(value)))
            .animation(reduceMotion ? nil : .spring(duration: 0.26), value: value)
    }
}
