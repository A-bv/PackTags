enum GaugeComparisonDirection {
    case above
    case below
    case inLine
}

struct GaugeComparison: Equatable {
    let magnitudePercent: Int
    let direction: GaugeComparisonDirection

    init(value: Double, average: Double) {
        let signedPercent = Self.signedPercent(value: value, average: average)
        magnitudePercent = abs(signedPercent)
        direction = Self.direction(forSignedPercent: signedPercent)
    }

    private static func signedPercent(value: Double, average: Double) -> Int {
        guard average != 0 else { return 0 }
        return Int((((value - average) / average) * 100).rounded())
    }

    private static func direction(forSignedPercent signedPercent: Int) -> GaugeComparisonDirection {
        if signedPercent > 0 { return .above }
        if signedPercent < 0 { return .below }
        return .inLine
    }
}
