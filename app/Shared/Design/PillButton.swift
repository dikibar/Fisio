import SwiftUI

struct PillButtonStyle: ButtonStyle {
    enum Kind {
        case main, dark, quiet, danger

        var background: Color {
            switch self {
            case .main: .action
            case .dark: .ink
            case .quiet: .quiet
            case .danger: .danger
            }
        }
    }

    let kind: Kind
    #if os(watchOS)
    private let size = CGFloat(17), height = CGFloat(44)
    #else
    private let size = CGFloat(18), height = CGFloat(58)
    #endif

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(size, .semibold))
            .modifier(OneLineUnlessLarge())
            .foregroundStyle(kind == .quiet ? Color.ink : .white)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: height.scaled)
            .background(kind.background, in: .capsule)
            .contentShape(.capsule)
            .modifier(Pressed(isPressed: configuration.isPressed))
    }

    private struct OneLineUnlessLarge: ViewModifier {
        @Environment(\.dynamicTypeSize) private var textSize

        func body(content: Content) -> some View {
            #if os(watchOS)
            content.lineLimit(1).minimumScaleFactor(0.7)
            #else
            content.lineLimit(textSize.isAccessibilitySize ? nil : 1).minimumScaleFactor(0.7)
                .multilineTextAlignment(.center).padding(.vertical, 8)
            #endif
        }
    }

    private struct Pressed: ViewModifier {
        let isPressed: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content.scaleEffect(isPressed && !reduceMotion ? 0.95 : 1).opacity(isPressed && reduceMotion ? 0.7 : 1)
                .animation(reduceMotion ? nil : .spring(duration: 0.25), value: isPressed)
        }
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    static func pill(_ kind: PillButtonStyle.Kind = .main) -> PillButtonStyle { PillButtonStyle(kind: kind) }
}
