import SwiftUI

/// First use: choose exercises, set arms and targets, check, send to the Watch.
struct SetupView: View {
    private enum Step: Hashable {
        case choose, unsupported, target(PlanItem), summary, connect, countFirst
    }

    let diary: TrainingDiary
    let refresh: () -> Void
    let onDone: () -> Void
    @State private var items: [PlanItem] = []
    @State private var path = NavigationPath()      // steps, and routes such as the guide
    @State private var hasSeenSummary = false

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeScreen { path.append(Step.choose) }
                .navigationDestination(for: Step.self) { step in
                    switch step {
                    case .choose:
                        ChooseScreen(items: $items, showUnsupported: { path.append(Step.unsupported) }) {
                            if let first = items.first { path.append(Step.target(first)) }
                        }
                    case .unsupported: UnsupportedScreen { path.removeLast() }
                    case .target(let item): TargetScreen(item: item) { save($0) }
                    case .summary:
                        SummaryScreen(items: $items, edit: { path.append(Step.target($0)) }) {
                            diary.save(items)
                            path = NavigationPath([Step.connect])      // the plan is saved, so there is no way back into the draft
                        }
                    case .connect: ConnectScreen(diary: diary, checkAgain: refresh, onDone: onDone).navigationBarBackButtonHidden()
                    case .countFirst: CountFirstScreen()
                    }
                }
                .navigationDestination(for: Route.self) { route in
                    RouteView(route: route, path: .constant([]), diary: diary, refresh: refresh) { _, _ in }
                }
        }
    }

    private func save(_ item: PlanItem) {
        // The first answer is a good guess for the others; the summary lets the user change each one.
        items = items.map { old in
            if old.exercise == item.exercise { return item }
            return hasSeenSummary ? old : PlanItem(old.exercise, right: item.right, left: item.left, sets: item.sets)
        }
        hasSeenSummary = true
        path = NavigationPath([Step.choose, .summary])
    }
}

private struct WelcomeScreen: View {
    let next: () -> Void

    var body: some View {
        GeometryReader { space in
            let scene = max(300, space.size.height * 0.58)
            ScrollView {
                VStack(spacing: 28) {
                    ZStack(alignment: .bottom) {
                        Glow()
                        PlacedPicture(picture: .exercise(.forwardElevation), rect: CGRect(x: -74, y: -4, width: 640, height: 698))
                        MuscleCallout()
                        Wave().fill(.white).frame(height: 28)
                    }
                    .frame(height: scene + space.safeAreaInsets.top)
                    .clipped()
                    TitleBlock(title: "Latihan bahu, dibandingkan dengan contohmu sendiri",
                               detail: "Data tetap di Apple Watch dan iPhone kamu. Aplikasi ini tidak memberi saran medis.")
                        .padding(.horizontal, 24)
                }
                .padding(.top, -space.safeAreaInsets.top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .topBlur(isHidden: true)
        }
        .background(.white)
        .bottomActions(on: .white) { Button(action: next) { ArrowLabel(title: "Mulai") }.buttonStyle(.pill(.dark)) }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct MuscleCallout: View {
    var body: some View {
        GeometryReader { space in
            let k = space.size.width / 393
            Path {
                $0.move(to: CGPoint(x: 140 * k, y: 214 * k))
                $0.addLine(to: CGPoint(x: 222 * k, y: 300 * k))
                $0.addLine(to: CGPoint(x: 240 * k, y: 300 * k))
            }
            .stroke(.ink, lineWidth: 1.5)
            JointDot().position(x: 140 * k, y: 214 * k)
            VStack(alignment: .leading, spacing: 2) {
                Text("Deltoid depan").font(.app(14, .semibold)).foregroundStyle(.ink)
                Text("Otot yang dilatih").font(.app(14)).foregroundStyle(.inkSoft)
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(.white, in: .rect(cornerRadius: 22))
            .position(x: 303 * k, y: 301 * k)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct ChooseScreen: View {
    @Binding var items: [PlanItem]
    let showUnsupported: () -> Void
    let next: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                TitleBlock(title: "Latihan apa yang diberikan?").padding(.bottom, 6)
                ForEach(Exercise.allCases) { exercise in
                    let isChosen = items.contains { $0.exercise == exercise }
                    Button { toggle(exercise) } label: {
                        ExerciseCard(movement: Movement(exercise: exercise, side: .right), isHighlighted: isChosen, height: 148) {
                            ChoiceLabel(exercise: exercise, isChosen: isChosen)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 12)
        }
        .background(.backdrop)
        .bottomActions {
            Button(action: next) { ArrowLabel(title: "Lanjut") }.buttonStyle(.pill(.dark))
                .disabled(items.isEmpty).opacity(items.isEmpty ? 0.35 : 1)
            Button(action: showUnsupported) {      // below the list it would be hidden
                Text("Latihanku tidak ada di sini").font(.app(17, .semibold)).foregroundStyle(.danger)
                    .frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
            }
        }
        .barTitle("")
    }

    private func toggle(_ exercise: Exercise) {
        if let index = items.firstIndex(where: { $0.exercise == exercise }) {
            items.remove(at: index)
        } else {
            let chosen = items.map(\.exercise) + [exercise]
            items = Exercise.allCases.filter(chosen.contains).map { exercise in
                items.first { $0.exercise == exercise } ?? PlanItem(exercise)
            }
        }
    }
}

private struct ChoiceLabel: View {
    let exercise: Exercise
    let isChosen: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(exercise.title).font(.app(23, .semibold, relativeTo: .title2)).foregroundStyle(.ink)
                .modifier(BesidePicture(width: 120))
            Spacer(minLength: 8)
            HStack(spacing: 10) {
                Image(systemName: isChosen ? "checkmark" : "plus")
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(isChosen ? .white : .ink)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 36, height: 36).background(isChosen ? .ink : .quiet, in: .circle)
                    .accessibilityHidden(true)
                Text(exercise.equipment).font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
            }
        }
        .multilineTextAlignment(.leading)
    }
}

private struct UnsupportedScreen: View {
    let back: () -> Void

    var body: some View {
        PicturePage(height: 420, edge: .fade) {
            ZStack {
                Color.backdrop
                PlacedPicture(picture: .plainTorso, rect: CGRect(x: -103, y: 64, width: 600, height: 450))
            }
        } content: {
            VStack(alignment: .leading, spacing: 22) {
                TitleBlock(title: "Latihanmu belum bisa dihitung",
                           detail: "Jam baru mengenali tiga latihan bahu di bawah ini. Kerjakan latihan lain sesuai arahan fisioterapis.")
                HStack(spacing: 12) {
                    ForEach(Exercise.allCases) { exercise in
                        VStack(alignment: .leading, spacing: 8) {
                            PlacedPicture(picture: .exercise(exercise), rect: rect(exercise), canvas: 107)
                                .frame(height: 100).background(.notice).clipShape(.rect(cornerRadius: 26))
                            Text(exercise.title).font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .bottomActions { Button("Kembali ke daftar", action: back).buttonStyle(.pill(.dark)) }
        .barTitle("")
    }

    private func rect(_ exercise: Exercise) -> CGRect {
        switch exercise {
        case .forwardElevation: CGRect(x: 0, y: -8, width: 104, height: 113)
        case .externalRotation: CGRect(x: -8, y: -12, width: 112, height: 122)
        case .trapeziusRow: CGRect(x: -8, y: -10, width: 104, height: 113)
        }
    }
}

private struct SummaryScreen: View {
    @Binding var items: [PlanItem]      // a plain value would be the one from before the last change
    let edit: (PlanItem) -> Void
    let send: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                TitleBlock(title: "Sudah sesuai arahan fisioterapis?").padding(.bottom, 12)
                ForEach(items) { item in SummaryCard(item: item) { edit(item) } }
                Text("Target bisa diubah kapan saja lewat Rencana di Hari ini.")
                    .foregroundStyle(.inkSoft).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 14)
            }
            .padding(.horizontal, 24)
        }
        .background(.backdrop)
        .bottomActions { Button(action: send) { ArrowLabel(title: "Kirim ke jam") }.buttonStyle(.pill(.dark)) }
        .barTitle("Ringkasan")
    }
}

private struct SummaryCard: View {
    let item: PlanItem
    let edit: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            ExerciseTile(movement: item.movements.first ?? Movement(exercise: item.exercise, side: .right))
            VStack(alignment: .leading, spacing: 4) {
                RowText(title: item.exercise.title, detail: item.scheduleText)
                HStack(alignment: .firstTextBaseline) {
                    Text(item.repsText).font(.app(40, .semibold, relativeTo: .title)).foregroundStyle(.ink)
                    Text("repetisi").font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
                    Spacer()
                    SmallButton(title: "Ubah", action: edit).accessibilityLabel("Ubah \(item.exercise.title)")
                }
            }
        }
        .padding(12).padding(.trailing, 4)
        .card()
    }
}

struct SmallButton: View {
    let title: String
    var background = Color.quiet
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
                .padding(.horizontal, 14).frame(minHeight: 44).background(background, in: .capsule)
        }
    }
}
