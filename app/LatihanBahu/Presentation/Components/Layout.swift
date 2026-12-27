import SwiftUI

extension View {
    /// White card with the soft shadow used everywhere.
    func card(radius: CGFloat = 32) -> some View {
        background(.white, in: .rect(cornerRadius: radius))
            .shadow(color: .danger.opacity(0.08), radius: 14, y: 6)
    }

    /// Short title in the middle of the navigation bar.
    func barTitle(_ title: String) -> some View {
        navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title).font(.app(17, .semibold)).foregroundStyle(.ink)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
    }

    /// Large pictures run under the navigation bar, so the system's blur there would cut them in two.
    @ViewBuilder func withoutTopBlur() -> some View {
        if #available(iOS 26, *) { scrollEdgeEffectHidden(true, for: .top) } else { self }
    }

    /// Buttons that stay at the bottom while the content scrolls.
    func bottomActions(on page: Color = .backdrop, @ViewBuilder _ actions: () -> some View) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10, content: actions)
                .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 8)
                .background {
                    LinearGradient(stops: [.init(color: page.opacity(0), location: 0), .init(color: page, location: 0.35)],
                                   startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea()
                }
        }
    }
}

/// Side by side, or below each other when the text is very large.
struct AdaptiveRow<Content: View>: View {
    var alignment = VerticalAlignment.center
    var spacing: CGFloat = 14
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing)) : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
    }
}

/// Keeps text beside the picture of a card. Very large text gets the full width; the card then has no picture.
struct BesidePicture: ViewModifier {
    let width: CGFloat
    @Environment(\.dynamicTypeSize) private var textSize

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: textSize.isAccessibilitySize ? .infinity : width, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct TitleBlock: View {
    let title: String
    var detail = ""
    var alignment = HorizontalAlignment.leading

    var body: some View {
        VStack(alignment: alignment, spacing: 8) {
            Text(title).font(.app(34, relativeTo: .largeTitle)).tracking(-0.8).lineSpacing(-2)
                .foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            if !detail.isEmpty {
                Text(detail).font(.app(17)).foregroundStyle(.inkSoft).lineSpacing(3)
            }
        }
        .multilineTextAlignment(alignment == .leading ? .leading : .center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .center)
    }
}

/// A picture placed as in the design, in points on a canvas of the given width. The left arm mirrors all of it.
struct PlacedPicture: View {
    let picture: Picture
    var side = Side.right
    let rect: CGRect
    var canvas: CGFloat = 393
    var isHighlighted = true

    var body: some View {
        GeometryReader { space in
            let k = space.size.width / canvas
            ShoulderPicture(picture: picture, side: side, isHighlighted: isHighlighted)
                .frame(width: rect.width * k, height: rect.height * k)
                .mask { LinearGradient(stops: [.init(color: isCutAtTop ? .clear : .black, location: 0), .init(color: .black, location: 0.12)],
                                       startPoint: .top, endPoint: .bottom) }
                .position(x: (side == .right ? rect.midX : canvas - rect.midX) * k, y: rect.midY * k)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// These drawings end at the neck or head, which would show as a straight line.
    private var isCutAtTop: Bool {
        switch picture {
        case .plainTorso, .armLevel, .armLow, .armGhost: true
        default: false
        }
    }
}

/// Lower edge of a large picture.
struct Wave: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: rect.height * 0.2))
            path.addCurve(to: CGPoint(x: rect.width, y: rect.height * 0.2),
                          control1: CGPoint(x: rect.width * 0.4, y: rect.height * 1.6), control2: CGPoint(x: rect.width * 0.65, y: -rect.height * 0.4))
            path.addLine(to: CGPoint(x: rect.width, y: rect.height + 1))
            path.addLine(to: CGPoint(x: 0, y: rect.height + 1))
        }
    }
}

/// A page with a large picture on top and text below. The picture reaches under the status bar.
struct PicturePage<Scene: View, Content: View>: View {
    enum Edge { case wave, sheet, fade }

    var height: CGFloat = 440
    var edge = Edge.wave
    @ViewBuilder let scene: Scene
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    Glow(center: UnitPoint(x: 0.45, y: 0.4))
                    scene
                    switch edge {
                    case .wave: Wave().fill(.white).frame(height: 28)
                    case .sheet: UnevenRoundedRectangle(topLeadingRadius: 40, topTrailingRadius: 40).fill(.white).frame(height: 40)
                    case .fade: LinearGradient(colors: [bottom.opacity(0), bottom], startPoint: .top, endPoint: .bottom).frame(height: 110)
                    }
                }
                .containerRelativeFrame(.vertical) { available, _ in min(height, available * 0.58) }     // leaves room for the text on small phones
                .overlay(alignment: .top) {      // keeps the bar title readable on dark muscle
                    LinearGradient(colors: [.white.opacity(0.85), .white.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 150)
                }
                .clipped()
                content
                    .padding(.horizontal, 24).padding(.bottom, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(bottom)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .withoutTopBlur()
        .ignoresSafeArea(edges: .top)
        .background(bottom, ignoresSafeAreaEdges: .all)
    }

    private var bottom: Color { edge == .fade ? .backdrop : .white }
}

/// The outline of a Watch, for steps that continue there.
struct WatchFrame<Content: View>: View {
    var isActive = true
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(width: 168, height: 200)
            .background(isActive ? .white : .quiet)
            .clipShape(.rect(cornerRadius: 44))
            .padding(9)
            .background(isActive ? .ink : Color.ink.opacity(0.12), in: .rect(cornerRadius: 53))
            .shadow(color: .danger.opacity(0.15), radius: 18, y: 10)
            .dynamicTypeSize(.large)            // a picture of the Watch, not text to read
            .accessibilityHidden(true)
    }
}

/// What the Watch shows, small.
struct WatchMock: View {
    let movement: Movement
    let title: String
    let detail: String
    let buttons: [(String, PillButtonStyle.Kind)]

    var body: some View {
        ZStack(alignment: .bottom) {
            Glow(center: UnitPoint(x: 0.2, y: 0.2))
            PlacedPicture(picture: .exercise(movement.exercise), side: movement.side, rect: CGRect(x: -10, y: 14, width: 220, height: 240), canvas: 208)
            LinearGradient(colors: [.white.opacity(0), .white, .white], startPoint: .top, endPoint: .bottom).frame(height: 125)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.app(15, .semibold)).foregroundStyle(.ink)
                Text(detail).font(.app(12)).foregroundStyle(.inkSoft)
                HStack(spacing: 5) {
                    ForEach(buttons, id: \.0) { label, kind in
                        Text(label).font(.app(13, .semibold)).foregroundStyle(kind == .quiet ? Color.ink : .white)
                            .frame(maxWidth: .infinity, minHeight: 36).background(kind.background, in: .capsule)
                    }
                }
                .padding(.top, 5)
            }
            .padding(10)
        }
    }
}
