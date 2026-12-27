import CoreML
import Foundation

/// The network from ml/recognise.py. It is not in git, because its training data has a GPL licence;
/// without the file the app compares with the person's other references only.
nonisolated struct CoreMLExerciseModel: ExerciseModel {
    private let url: URL

    init?() {
        guard let url = Bundle.main.url(forResource: "ShoulderExercise", withExtension: "mlmodelc") else { return nil }
        self.url = url
    }

    func likelihoods(_ windows: [[[Double]]]) -> [[String: Double]]? {
        let setup = MLModelConfiguration()
        setup.computeUnits = .cpuOnly          // small, and allowed while the wrist is down
        guard let model = try? MLModel(contentsOf: url, configuration: setup) else { return nil }
        let names = Self.metadata(of: model, "classes").split(separator: ",").map(String.init)
        return try? windows.map { window in
            let motion = try MLMultiArray(shape: [1, NSNumber(value: window.count), 6], dataType: .float32)
            for (i, value) in window.joined().enumerated() { motion[i] = NSNumber(value: value) }
            let result = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["motion": motion]))
            guard let likely = result.featureValue(for: "probabilities")?.multiArrayValue, likely.count == names.count else {
                throw CocoaError(.coderInvalidValue)
            }
            return Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, likely[$0].doubleValue) })
        }
    }

    /// What the network said in Python about the made-up window of ml/recognise.py, in the order of `classes`.
    func expectedExample() throws -> [Double] {
        let text = Self.metadata(of: try MLModel(contentsOf: url), "example")
        return try JSONDecoder().decode([Double].self, from: Data(text.utf8))
    }

    func classes() throws -> [String] {
        Self.metadata(of: try MLModel(contentsOf: url), "classes").split(separator: ",").map(String.init)
    }

    private static func metadata(of model: MLModel, _ key: String) -> String {
        (model.modelDescription.metadata[.creatorDefinedKey] as? [String: String])?[key] ?? ""
    }
}
