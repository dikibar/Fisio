import Foundation
import Testing
@testable import LatihanBahu_Watch_App

/// Only used to find the test bundle.
private final class BundleMarker {}

/// Swift must give the same answers as Python. Fixtures/ links to the files that ml/fixtures.py writes.
struct MethodTests {
    private func fixture<Content: Decodable>(_ name: String, _ type: Content.Type) throws -> Content {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(type, from: Data(contentsOf: #require(Bundle(for: BundleMarker.self).url(forResource: name, withExtension: "json"))))
    }

    private struct Reps: Decodable {
        struct Case: Decodable { let name: String, samples: [[Double]], countedAt: [Int] }
        let cases: [Case]
    }

    private struct References: Decodable {
        struct Case: Decodable { let name: String, samples: [[Double]], score: Double?, ratio: Double? }
        let reference: [[Double]], other: [[Double]], cases: [Case]
    }

    @Test func countsAtTheSameSamplesAsPython() throws {
        let cases = try fixture("reps", Reps.self).cases
        #expect(cases.count == 7)
        for example in cases {
            var counter = RepCounter()
            let counted = example.samples.indices.filter { i in
                let w = example.samples[i]
                return counter.add(SIMD3(w[0], w[1], w[2]))
            }
            #expect(counted == example.countedAt, "\(example.name)")
            #expect(counter.count == example.countedAt.count)
        }
    }

    @Test func scoresLikePython() throws {
        let fixture = try fixture("reference", References.self)
        #expect(fixture.cases.count == 5)
        for example in fixture.cases {
            let score = Comparator.score(example.samples, reference: fixture.reference)
            if let expected = example.score {
                #expect(abs(try #require(score) - expected) < 1e-9, "\(example.name)")
            } else {
                #expect(score == nil, "\(example.name)")
            }
        }
    }

    @Test func findsAnotherExerciseLikePython() throws {
        let fixture = try fixture("reference", References.self)
        for example in fixture.cases {
            let ratio = Comparator.ratio(example.samples, to: fixture.other, than: fixture.reference)
            if let expected = example.ratio {
                #expect(abs(try #require(ratio) - expected) < 1e-9, "\(example.name)")
            } else {
                #expect(ratio == nil, "\(example.name)")
            }
        }
    }

    @Test func aShortReferenceGivesNoScore() throws {
        let reference = try fixture("reference", References.self).reference
        #expect(Comparator.score(reference, reference: Array(reference.prefix(499))) == nil)
        #expect(Comparator.score([], reference: reference) == nil)
    }

    @Test func shortRepsAreDescribedByPlace() {
        let high = [1.0, 0.97, 1.0]
        #expect(ShortReps(heights: []) == .none && ShortReps(heights: high) == .none)
        #expect(ShortReps(heights: high + [0.7, 0.6, 0.5]) == .last(3))
        #expect(ShortReps(heights: high + [0.7, 0.6] + high) == .middle(2))
        #expect(ShortReps(heights: [0.5] + high + [0.6]) == .scattered(2))
        #expect(ShortReps(heights: [0.5, 0.5] + high) == .scattered(2))
    }
}
