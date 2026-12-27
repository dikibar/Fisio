import SwiftUI

/// The set is far from the chosen exercise and much closer to another one. Only the user knows which it was.
struct WhichExerciseScreen: View {
    let flow: WorkoutFlow
    let chosen: Movement
    let read: Movement

    var body: some View {
        WatchScreen(title: "Latihan mana?") {
            VStack(spacing: 5) {
                Choice(movement: chosen, detail: "Pilihanmu", action: flow.keepExercise)
                Choice(movement: read, detail: "Terbaca jam", action: flow.switchExercise)
            }
        } actions: {}
    }
}

private struct Choice: View {
    let movement: Movement
    let detail: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ExerciseLabel(movement: movement, detail: detail)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

struct ExerciseSwitchedScreen: View {
    let flow: WorkoutFlow
    let old: Movement
    let set: WorkoutSet

    var body: some View {
        WatchScreen {
            VStack(spacing: CGFloat(12).scaled) {
                HStack(spacing: 12) {
                    ExerciseThumbnail(exercise: old.exercise, side: old.side).opacity(0.4)
                    Image(systemName: "arrow.right").font(.system(size: 18, weight: .semibold)).accessibilityHidden(true)
                    ExerciseThumbnail(exercise: set.movement.exercise, side: set.movement.side)
                }
                Message(title: "Jadi \(set.movement.exercise.shortTitle)", detail: "\(set.counted) repetisi ikut pindah", alignment: .center)
            }
        } actions: {
            Button("Lihat hasil") { flow.show(.result(set.id)) }.buttonStyle(.pill(.dark))
        }
    }
}
