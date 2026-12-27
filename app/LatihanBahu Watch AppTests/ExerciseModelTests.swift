import Foundation
import Testing
@testable import LatihanBahu_Watch_App

nonisolated struct FakeModel: ExerciseModel {
    var answer: [String: Double] = [:]
    func likelihoods(_ windows: [[[Double]]]) -> [[String: Double]]? { windows.map { _ in answer } }
}

struct RecogniserTests {
    private struct Changing: ExerciseModel {
        let answers: [[String: Double]]?
        func likelihoods(_ windows: [[[Double]]]) -> [[String: Double]]? { answers }
    }

    private let samples = Array(repeating: [0.0, 0, -1, 0, 0, 0], count: 400)

    @Test func windowsAreAveraged() {
        let one = Changing(answers: [["trapezius_row": 1], ["forward_elevation": 0.6, "trapezius_row": 0.4], ["forward_elevation": 0.6, "trapezius_row": 0.4]])
        #expect(Recogniser.exercise(samples, with: one) == .trapeziusRow)
    }

    @Test func aModelThatFailsSaysNothing() { #expect(Recogniser.exercise(samples, with: Changing(answers: nil)) == nil) }

    @Test func aSetShorterThanOneWindowSaysNothing() { #expect(Recogniser.exercise(Array(samples.prefix(199)), with: FakeModel(answer: ["trapezius_row": 1])) == nil) }
}

/// Skipped when the model file has not been made with `python ml/recognise.py export`.
@Suite(.enabled(if: CoreMLExerciseModel() != nil))
struct CoreMLExerciseModelTests {
    @Test func givesTheSameAnswerAsPython() throws {
        let model = try #require(CoreMLExerciseModel())
        let window = (0..<200).map { i in (1...6).map { sin(Double($0 * i) / 50) } }
        let answer = try #require(model.likelihoods([window])?.first)
        for (name, expected) in zip(try model.classes(), try model.expectedExample()) { #expect(abs(answer[name]! - expected) < 0.01) }
    }

    @Test func knowsEveryExerciseOfTheApp() throws {
        let classes = try #require(CoreMLExerciseModel()).classes()
        #expect(Exercise.allCases.allSatisfy { classes.contains($0.rawValue) })
    }

    @Test func aLongSetIsReadQuickly() throws {
        let model = try #require(CoreMLExerciseModel()), samples = Array(repeating: [0.0, 0, -1, 0, 0, 0], count: 40 * 50)
        let time = ContinuousClock().measure { _ = Recogniser.exercise(samples, with: model) }
        print("Core ML, 40 s set with loading: \(time)")
        #expect(time < .seconds(1.5))          // the time that the comparing screen shows anyway
    }
}
