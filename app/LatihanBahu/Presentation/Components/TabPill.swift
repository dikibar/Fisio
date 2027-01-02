import SwiftUI

enum AppTab: CaseIterable, Identifiable {
    case today, history, references

    var id: Self { self }

    var title: String {
        switch self {
        case .today: "Hari ini"
        case .history: "Riwayat"
        case .references: "Acuan"
        }
    }

    var symbol: String {
        switch self {
        case .today: "calendar"
        case .history: "chart.bar"
        case .references: "person"
        }
    }
}

/// The app's own tab bar, shown on the first screen of every tab.
struct TabPill: View {
    @Binding var tab: AppTab
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                let isSelected = item == tab
                Button { tab = item } label: {
                    // Large text needs the whole width, so the picture moves above it.
                    (textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 3)) : AnyLayout(HStackLayout(spacing: 7))) {
                        Image(systemName: item.symbol).font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(isSelected ? .glow : .ink)
                            .accessibilityHidden(true)
                        Text(item.title).font(.app(15, isSelected ? .semibold : .medium)).foregroundStyle(isSelected ? .white : .ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 6).padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(isSelected ? .ink : .clear, in: .capsule)
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(6)
        .background(.white, in: .capsule)
        .shadow(color: .danger.opacity(0.12), radius: 16, y: 6)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
        .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 4)
        .background {      // content fades out below the bar instead of being cut by it
            let page = tab == .references ? Color.backdrop : .white
            LinearGradient(stops: [.init(color: page.opacity(0), location: 0), .init(color: page, location: 0.3)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }
}
