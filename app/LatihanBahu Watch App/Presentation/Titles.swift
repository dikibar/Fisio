extension RecordingName.Exercise {
    var title: String {
        switch self {
        case .forwardElevation: "Angkat depan"
        case .externalRotation: "Rotasi luar"
        case .trapeziusRow: "Tarikan trapezius"
        }
    }
}

extension RecordingName.Kind {
    var title: String {
        switch self {
        case .ref1: "Acuan 1"
        case .ref2: "Acuan 2"
        case .ref3: "Acuan 3"
        case .good: "Benar"
        case .short: "Pendek"
        case .fast: "Cepat"
        case .form: "Bentuk berubah"
        }
    }
}

extension RecordingFailure {
    var message: String {
        switch self {
        case .sensorUnavailable: "Sensor gerak tidak tersedia di perangkat ini."
        case .motionDenied: "Izin gerak ditolak. Aktifkan di Settings, Privacy & Security, Motion & Fitness."
        case .alreadyRecorded: "Set ini sudah direkam. Hapus rekaman lama untuk mengulang."
        case .other(let detail): "Rekaman berhenti: \(detail)"
        }
    }
}
