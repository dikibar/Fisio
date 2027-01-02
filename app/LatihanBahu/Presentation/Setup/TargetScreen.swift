import SwiftUI

/// Arms, reps and sets of one exercise. Used in setup and when the plan changes.
struct TargetScreen: View {
    @State private var item: PlanItem
    private let onSave: (PlanItem) -> Void
    private let onStop: (() -> Void)?
    @State private var asksToStop = false

    init(item: PlanItem, onStop: (() -> Void)? = nil, onSave: @escaping (PlanItem) -> Void) {
        _item = State(initialValue: item)
        self.onStop = onStop
        self.onSave = onSave
    }

    var body: some View {
        PicturePage(height: 424, edge: .sheet) {
            ArmPicker(item: $item)
        } content: {
            VStack(spacing: 18) {
                ForEach(item.movements, id: \.self) { movement in
                    TargetRow(value: target(movement.side), range: PlanItem.repRange,
                              text: item.movements.count == 1 ? "repetisi\nper set" : "repetisi per set\nlengan \(movement.side.lower)",
                              isCompact: item.movements.count > 1)
                    Divider()
                }
                TargetRow(value: $item.sets, range: PlanItem.setRange,
                          text: item.movements.count == 1 ? "set\nper hari" : "set per hari\ntiap lengan", isCompact: item.movements.count > 1)
                if onStop != nil {
                    Button { asksToStop = true } label: {
                        Text("Hentikan latihan ini").font(.app(17, .semibold)).foregroundStyle(.danger)
                            .frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
                    }
                    .padding(.top, 6)
                }
            }
            .padding(.top, 4)
        }
        .bottomActions(on: .white) { Button("Simpan") { onSave(item) }.buttonStyle(.pill(.dark)) }
        .barTitle(item.exercise.title)
        .guideLink(item.movements.first ?? Movement(exercise: item.exercise, side: .right))
        .sheet(isPresented: $asksToStop) {
            SheetCard(title: "Hentikan \(item.exercise.title)?",
                      detail: "Latihan ini hilang dari rencana di jam. Riwayat dan acuannya tetap tersimpan.") {} actions: {
                Button("Hentikan latihan") {
                    asksToStop = false
                    onStop?()
                }
                .buttonStyle(.pill(.danger))
                Button("Batal") { asksToStop = false }.buttonStyle(.pill(.quiet))
            }
        }
    }

    private func target(_ side: Side) -> Binding<Int> {
        Binding { item[side] ?? 12 } set: { item[side] = $0 }
    }
}

private struct TargetRow: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let text: String
    let isCompact: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                // Hidden from VoiceOver, because the buttons already say the value and what it is.
                NumberText(value: value, size: isCompact ? 42 : 78).frame(width: isCompact ? 60 : 98, alignment: .leading).accessibilityHidden(true)
                if !textSize.isAccessibilitySize { words }
                Spacer(minLength: 0)
                StepperButtons(value: $value, range: range, label: text.replacingOccurrences(of: "\n", with: " "))
            }
            if textSize.isAccessibilitySize { words }
        }
    }

    private var words: some View {
        Text(text).font(.app(17, .semibold)).foregroundStyle(.inkSoft).fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
    }
}

/// Tap a shoulder to train it. At least one stays chosen.
private struct ArmPicker: View {
    @Binding var item: PlanItem

    var body: some View {
        ZStack {
            PlacedPicture(picture: .torso, rect: Self.torso, isHighlighted: item.right != nil)
            // The picture highlights one shoulder, so the other one is the same muscle mirrored.
            PlacedPicture(picture: .torso, side: .left, rect: Self.torso, isHighlighted: item.left != nil)
                .mask(alignment: .trailing) { GeometryReader { space in Rectangle().frame(width: space.size.width / 2).offset(x: space.size.width / 2) } }
            GeometryReader { space in
                let k = space.size.width / 393
                ForEach(Side.allCases) { side in
                    let isChosen = item[side] != nil
                    Button { toggle(side) } label: {
                        VStack(spacing: 14) {
                            JointDot(color: isChosen ? .ink : .inkSoft)
                            HStack(spacing: 6) {
                                if isChosen { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)) }
                                Text(side.title).font(.app(14, .semibold))
                            }
                            .foregroundStyle(isChosen ? .white : .ink)
                            .padding(.horizontal, 14).frame(height: 44)
                            .background(isChosen ? .ink : .white, in: .capsule)
                        }
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    }
                    .buttonStyle(.plain)
                    .position(x: (side == .right ? 66 : 327) * k, y: 243 * k)
                    .accessibilityLabel("Lengan \(side.lower)")
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
    }

    private static let torso = CGRect(x: -54, y: 108, width: 500, height: 375)

    private func toggle(_ side: Side) {
        let other: Side = side == .right ? .left : .right
        if item[side] == nil {
            item[side] = item[other] ?? 12
        } else if item[other] != nil {
            item[side] = nil
        } else {
            item[other] = item[side]     // tapping the only arm switches to the other one
            item[side] = nil
        }
    }
}
