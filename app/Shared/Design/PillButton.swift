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
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(kind == .quiet ? Color.ink : .white)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: height.scaled)
            .background(kind.background, in: .capsule)
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    static func pill(_ kind: PillButtonStyle.Kind = .main) -> PillButtonStyle { PillButtonStyle(kind: kind) }
}
