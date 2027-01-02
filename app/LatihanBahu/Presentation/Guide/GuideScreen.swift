import SwiftUI

/// How an exercise is done: a moving picture that can be stopped and moved by hand, the angle, the muscle and three steps.
struct GuideScreen: View {
    let movement: Movement
    @State private var clock = GuideClock()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let guide = movement.exercise.guide
        PicturePage(height: 480, fadesTop: false) {
            GuideTimeline(clock: clock) { GuideScene(movement: movement, moment: $0) }
        } content: {
            VStack(alignment: .leading, spacing: 30) {
                GuideTimeline(clock: clock) { moment in
                    VStack(alignment: .leading, spacing: 26) {
                        GuideControls(clock: $clock, moment: moment, guide: guide)
                        GuideSteps(guide: guide, phase: moment.phase)
                    }
                }
                Divider()
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Circle().fill(.action).frame(width: 14, height: 14).accessibilityHidden(true)
                    RowText(title: movement.exercise.muscle, detail: "Otot yang dilatih, berwarna di gambar. \(movement.exercise.equipment).")
                }
                .accessibilityElement(children: .combine)
                Text("Sudut ini gambaran umum, bukan hasil ukur. Ikuti batas dari fisioterapismu, dan cukup sampai yang masih nyaman.")
                    .font(.app(14, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
            }
            .padding(.top, 6)
        }
        .barTitle(movement.title)
        .onAppear { if reduceMotion { clock.hold(1) } }
    }
}

private struct GuideScene: View {
    let movement: Movement
    let moment: GuideMoment

    var body: some View {
        let guide = movement.exercise.guide
        GeometryReader { space in
            let top: CGFloat = 84, size = min(space.size.width, space.size.height - top)      // the bar covers the top
            let scale = size / 390
            MovingShoulder(movement: movement, progress: moment.progress)
                .frame(width: size, height: size)
                .position(x: space.size.width / 2, y: top + size / 2)
            VStack(alignment: .leading, spacing: 0) {
                Text(guide.angleText(at: moment.progress)).font(.app(56 * scale, .semibold, relativeTo: .largeTitle)).monospacedDigit().foregroundStyle(.ink)
                Text(guide.angleNote(at: moment.progress)).font(.app(14, .semibold, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)      // part of the picture
            .frame(width: 130, alignment: .leading)
            .position(x: movement.side == .right ? space.size.width - 89 : 89, y: top + 58 * scale)      // where the arm never comes
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(guide.description)
        .accessibilityAddTraits(.isImage)
    }
}

private struct GuideControls: View {
    @Binding var clock: GuideClock
    let moment: GuideMoment
    let guide: MovementGuide

    var body: some View {
        HStack(spacing: 16) {
            Button { clock.toggle() } label: {
                Image(systemName: clock.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 56, height: 56).background(.ink, in: .circle)
            }
            .accessibilityLabel(clock.isPlaying ? "Jeda" : "Putar")
            Slider(value: Binding { moment.progress } set: { clock.hold($0) })
                .tint(.action)
                .accessibilityLabel("Posisi lengan")
                .accessibilityValue("\(guide.angleText(at: moment.progress)) \(guide.angleNote(at: moment.progress))")
        }
    }
}

/// The three steps. The one in the picture stands out.
private struct GuideSteps: View {
    let guide: MovementGuide
    let phase: GuideMoment.Phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            row(1, guide.ready, isNow: phase == .ready)
            row(2, guide.out, isNow: phase == .out || phase == .hold)
            row(3, guide.back, isNow: phase == .back)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: phase)
    }

    private func row(_ number: Int, _ step: MovementGuide.Step, isNow: Bool) -> some View {
        HStack(spacing: 16) {
            Text(number, format: .number).font(.app(17, .semibold)).foregroundStyle(isNow ? .white : .ink)
                .frame(width: 48, height: 48).background(isNow ? .action : .quiet, in: .circle)
            RowText(title: step.title, detail: step.detail)
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// "Cara" in the navigation bar, where the user chooses, changes or records an exercise.
    func guideLink(_ movement: Movement) -> some View {
        toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.guide(movement)) { Text("Cara gerak").font(.app(17, .semibold)) }
                    .accessibilityLabel("Cara gerak \(movement.exercise.title)")
            }
        }
    }
}
