import SwiftUI

/// How an exercise is done. Tap to stop it, turn the crown to move the arm.
struct GuideScreen: View {
    let movement: Movement
    @State private var clock = GuideClock()
    @State private var crown = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let guide = movement.exercise.guide
        GuideTimeline(clock: clock) { moment in
            let angle = guide.angleText(at: moment.progress), note = guide.angleNote(at: moment.progress)
            Button { clock.toggle() } label: {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Message(title: guide.step(moment.phase).title, detail: "\(angle) \(note)").monospacedDigit()
                    HStack(spacing: 6) {
                        Circle().fill(.action).frame(width: 9, height: 9)
                        Text(movement.exercise.muscle).font(.app(15, .semibold, relativeTo: .subheadline)).foregroundStyle(.ink)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal, 12).padding(.bottom, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { GuideBackdrop(movement: movement, progress: moment.progress) }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(guide.description)
            .accessibilityValue("\(angle) \(note). Otot yang dilatih: \(movement.exercise.muscle)")
            .accessibilityHint(clock.isPlaying ? "Ketuk untuk menjeda" : "Ketuk untuk memutar")
            .accessibilityAddTraits(.isButton)
        }
        .ignoresSafeArea()
        .background(.white, ignoresSafeAreaEdges: .all)
        .preferredColorScheme(.light)
        .toolbarColorScheme(.light, for: .navigationBar)
        .focusable()
        .digitalCrownRotation($crown, from: -1000, through: 1000, by: 0.02, sensitivity: .low, isContinuous: false)
        .digitalCrownAccessory(.hidden)
        .onChange(of: crown) { old, new in      // only the turn counts, so the arm goes on from where it is
            clock.hold(min(1, max(0, clock.moment(at: .now).progress + new - old)))
        }
        .onAppear { if reduceMotion { clock.hold(1) } }
    }
}

extension View {
    func guideSheet(_ movement: Movement, isPresented: Binding<Bool>) -> some View {
        sheet(isPresented: isPresented) { GuideScreen(movement: movement) }
            .tint(.white)      // the guide's close button; the action colour is for the muscle there
    }
}

private struct GuideBackdrop: View {
    let movement: Movement
    let progress: Double

    var body: some View {
        GeometryReader { space in
            let size = space.size.height - 80      // the text needs the rest
            ZStack(alignment: .top) {
                Color.white
                Glow(center: UnitPoint(x: movement.side == .right ? 0.3 : 0.7, y: 0.3))
                MovingShoulder(movement: movement, progress: progress)
                    .frame(width: size, height: size)
                    .mask { LinearGradient(stops: [.init(color: .black, location: 0.84), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom) }
                    .offset(y: space.size.height * 0.06)
            }
            .frame(width: space.size.width, height: space.size.height)
        }
    }
}
