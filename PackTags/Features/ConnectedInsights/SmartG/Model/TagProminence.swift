enum TagProminence: Equatable {
    case high
    case medium
    case low

    private static let highShareOfMostUsed = 2.0 / 3.0
    private static let mediumShareOfMostUsed = 1.0 / 3.0

    init(postCount: Int, mostUsedPostCount: Int) {
        guard mostUsedPostCount > 0 else {
            self = .low
            return
        }
        let shareOfMostUsed = Double(postCount) / Double(mostUsedPostCount)
        if shareOfMostUsed >= Self.highShareOfMostUsed {
            self = .high
        } else if shareOfMostUsed >= Self.mediumShareOfMostUsed {
            self = .medium
        } else {
            self = .low
        }
    }
}
