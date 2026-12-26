import Foundation

/// Which set a recording holds. The file name is the contract with ml/, see tiket.md "Format rekaman".
nonisolated struct RecordingName: Equatable {
    enum Exercise: String, CaseIterable {
        case forwardElevation = "forward_elevation"
        case externalRotation = "external_rotation"
        case trapeziusRow = "trapezius_row"
    }

    enum Kind: String, CaseIterable {
        case ref1, ref2, ref3, good, short, fast, form
    }

    let person: Int
    let day: Int
    let exercise: Exercise
    let kind: Kind

    var fileName: String {
        String(format: "P%02d_d%d_", person, day) + "\(exercise.rawValue)_\(kind.rawValue).csv"
    }
}
