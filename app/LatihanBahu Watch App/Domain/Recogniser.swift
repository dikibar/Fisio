import Foundation

/// Which exercise a whole set was, without needing a reference. Same rule as ml/recognise.py.
nonisolated enum Recogniser {
    /// Nil when the model is not sure, or read an exercise that the app does not have.
    static func exercise(_ samples: [[Double]], with model: ExerciseModel) -> Exercise? {
        guard let windows = model.likelihoods(Comparator.windows(samples)), !windows.isEmpty else { return nil }
        let total = windows.reduce(into: [String: Double]()) { sum, window in sum.merge(window, uniquingKeysWith: +) }
        guard let best = total.max(by: { $0.value < $1.value }), best.value / Double(windows.count) > Method.sureExercise else { return nil }
        return Exercise(rawValue: best.key)
    }
}
