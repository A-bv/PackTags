import Foundation

enum SavedHashtagWindow {
    static let lengthInDays = 7
    static let searchLimit = 30

    private static let secondsPerDay: TimeInterval = 86_400

    static func daysLeft(addedOn searchDate: Date, now: Date, calendar: Calendar = .current) -> Int {
        let secondsLeft = windowEnd(for: searchDate, calendar: calendar).timeIntervalSince(now)
        guard secondsLeft > 0 else { return 0 }
        return wholeDaysRoundedUp(secondsLeft)
    }

    static func windowStart(now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: -lengthInDays, to: now) ?? now
    }

    private static func windowEnd(for searchDate: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: lengthInDays, to: searchDate) ?? searchDate
    }

    private static func wholeDaysRoundedUp(_ seconds: TimeInterval) -> Int {
        Int((seconds / secondsPerDay).rounded(.up))
    }
}
