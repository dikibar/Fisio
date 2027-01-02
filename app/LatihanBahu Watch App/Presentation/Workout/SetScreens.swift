import SwiftUI

struct TodayScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: "Hari ini") {
            ScrollView {
                VStack(spacing: 5) {
                    if let problem = flow.book.problem { Message(title: "Belum tersimpan", detail: problem) }
                    ForEach(flow.book.plan?.items ?? []) { item in
                        ExerciseRow(item: item, progress: item.progress(flow.today)) {
                            flow.choose(item.exercise)
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
        } actions: {}
    }
}

private struct ExerciseRow: View {
    let item: PlanItem
    let progress: (done: Int, total: Int)
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ExerciseLabel(movement: item.movements.first ?? Movement(exercise: item.exercise, side: .right),
                          detail: "\(progress.done) dari \(progress.total) set")
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// One exercise in a list.
struct ExerciseLabel: View {
    let movement: Movement
    let detail: String

    var body: some View {
        HStack(spacing: 8) {
            ExerciseThumbnail(exercise: movement.exercise, side: movement.side, size: CGFloat(48).scaled)
            VStack(alignment: .leading, spacing: 0) {
                Text(movement.exercise.title).font(.app(16, .semibold)).lineLimit(2).minimumScaleFactor(0.8)
                Text(detail).font(.app(15)).foregroundStyle(.inkSoft)
            }
            .foregroundStyle(.ink)
            Spacer(minLength: 0)
        }
        .padding(7)
        .background(.quiet, in: .rect(cornerRadius: 24))
    }
}

struct PrepareScreen: View {
    let flow: WorkoutFlow
    let assignment: Assignment
    @State private var showsGuide = false

    var body: some View {
        let movement = assignment.movement, mustMoveWatch = flow.mustMoveWatch(to: movement.side)
        WatchScreen(back: flow.goHome, movement: movement, target: flow.targetAngle(movement)) {
            VStack(alignment: movement.side == .right ? .trailing : .leading, spacing: 0) {
                Text(movement.exercise.title).font(.app(19, .semibold, relativeTo: .headline))
                Text(movement.exercise.targetText(flow.targetAngle(movement))).font(.app(24, .semibold, relativeTo: .title3)).foregroundStyle(.action)
                Text(mustMoveWatch ? "Pindahkan jam ke \(movement.side.lower)" : "\(movement.side.title), \(assignment.target) repetisi")
                    .font(.app(15, relativeTo: .subheadline)).foregroundStyle(.inkSoft)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .shadow(color: .white, radius: 2).shadow(color: .white, radius: 4)      // keeps the words apart from the arm behind them
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, alignment: movement.side == .right ? .trailing : .leading)      // beside the body
            .accessibilityElement(children: .combine)
        } actions: {
            Button("Cara") { showsGuide = true }.buttonStyle(.pill(.quiet)).accessibilityLabel("Cara gerak")
            Button("Mulai") { flow.start(.workout(assignment)) }.buttonStyle(.pill())
        }
        .guideSheet(movement, isPresented: $showsGuide)
    }
}

struct CountdownScreen: View {
    let left: Int
    /// Where the exercise begins: the angle and the count need the arm there.
    let ready: MovementGuide.Step

    var body: some View {
        WatchScreen {
            VStack(spacing: 4) {
                CountdownMark(left: left).frame(width: CGFloat(120).scaled, height: CGFloat(120).scaled)
                Message(title: ready.title, detail: ready.detail, alignment: .center)
            }
        } actions: {}
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mulai dalam \(left). \(ready.title). \(ready.detail).")
    }
}

struct CountingScreen: View {
    let flow: WorkoutFlow
    @Environment(\.isLuminanceReduced) private var isDimmed

    var body: some View {
        if isDimmed {
            DimmedCount(count: flow.live.count, target: flow.target)
        } else if flow.live.count >= flow.target {
            ReachedScreen(flow: flow)
        } else {
            RunningScreen(flow: flow)
        }
    }
}

private struct RunningScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        if let movement = flow.job?.movement {
            MovingScreen(flow: flow, movement: movement, title: "Rep \(flow.live.count) dari \(flow.target)",
                         goal: "Target \(movement.exercise.angleText(flow.targetAngle))", target: flow.targetAngle) {}
        }
    }
}

private struct ReachedScreen: View {
    let flow: WorkoutFlow
    @State private var isLarge = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let extra = flow.live.count - flow.target
        WatchScreen(title: flow.setTitle, glows: true) {
            VStack(spacing: 0) {
                ZStack {
                    Confetti(spread: CGFloat(88).scaled)
                    RepRing(count: flow.live.count, target: flow.target, width: CGFloat(11).scaled)
                        .scaleEffect(isLarge && !reduceMotion ? 1.08 : 1)
                    BigNumber(value: flow.live.count, size: 44)
                }
                .frame(idealHeight: CGFloat(110).scaled, maxHeight: .infinity)
                Text(extra > 0 ? "\(extra) di atas target" : "Target tercapai").font(.app(15))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(flow.live.count) repetisi, \(extra > 0 ? "\(extra) di atas target" : "target tercapai")")
        } actions: {
            Button("Selesai", action: flow.finish).buttonStyle(.pill(.dark))
        }
        .task {
            withAnimation(.spring(duration: 0.25)) { isLarge = true }
            try? await Task.sleep(for: .seconds(0.25))
            withAnimation(.spring(duration: 0.25)) { isLarge = false }
        }
    }
}

/// Lowered wrist: black, thin and without anything that moves.
struct DimmedCount: View {
    let count: Int
    let target: Int

    var body: some View {
        ZStack {
            RepRing(count: count, target: target, width: 5, isDimmed: true)
            Text(count, format: .number).font(.app(72, .semibold, relativeTo: .largeTitle)).foregroundStyle(.notice)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black, ignoresSafeAreaEdges: .all)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) dari \(target) repetisi")
    }
}

struct ConfirmEndScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: flow.setTitle) {
            SmallRing(count: flow.live.count, target: flow.target, title: "Akhiri di \(flow.live.count)?", detail: "Target \(flow.target) repetisi")
        } actions: {
            Button("Akhiri", action: flow.finish).buttonStyle(.pill(.quiet))
            Button("Lanjut", action: flow.carryOn).buttonStyle(.pill())
        }
    }
}

struct UnreadScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: flow.setTitle) {
            SmallRing(count: 0, target: flow.target, title: "Belum terbaca", detail: "Cek tali dan lengannya")
        } actions: {
            Button("Akhiri", action: flow.goHome).buttonStyle(.pill(.quiet))
            Button("Ulangi", action: flow.startAgain).buttonStyle(.pill())
        }
    }
}

private struct SmallRing: View {
    let count: Int
    let target: Int
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                RepRing(count: count, target: target, width: CGFloat(8).scaled)
                BigNumber(value: count, size: 32)
            }
            .frame(height: CGFloat(84).scaled)
            .accessibilityHidden(true)
            Message(title: title, detail: detail, alignment: .center)
        }
    }
}

struct InterruptedScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: "Terhenti") {
            VStack(spacing: 0) {
                BigNumber(value: flow.interruptedReps, size: 92)
                Text("repetisi tersimpan").font(.app(15)).foregroundStyle(.inkSoft)
            }
            .accessibilityElement(children: .combine)
        } actions: {
            Button("Akhiri", action: flow.finish).buttonStyle(.pill(.quiet))
            Button("Lanjut", action: flow.continueInterrupted).buttonStyle(.pill())
        }
    }
}

struct ComparingScreen: View {
    let flow: WorkoutFlow

    var body: some View {
        WatchScreen(title: flow.setTitle) {
            VStack(spacing: CGFloat(16).scaled) {
                Ribbon(heights: flow.liveHeights, staggered: true).frame(height: CGFloat(52).scaled).padding(.horizontal, 4)
                let hasReference = flow.job.map { flow.book.references[$0.movement] != nil } ?? false
                Message(title: hasReference ? "Membandingkan" : "Membaca gerakan", detail: hasReference ? "dengan acuanmu" : "latihan apa ini",
                        alignment: .center)
            }
        } actions: {}
    }
}
