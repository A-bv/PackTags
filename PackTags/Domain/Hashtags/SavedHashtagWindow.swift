import Foundation

/// Instagram counts each searched hashtag toward its weekly limit for seven days. The
/// saved list and the store both use this window, so they never disagree.
enum SavedHashtagWindow {
    static let days = 7

    private static let secondsPerDay: TimeInterval = 86_400

    /// Days left before the hashtag leaves the window, counting a started day as a full
    /// one, and 0 once it has left.
    static func daysLeft(addedOn addDate: Date, now: Date, calendar: Calendar = .current) -> Int {
        let secondsLeft = expiry(of: addDate, calendar: calendar).timeIntervalSince(now)
        guard secondsLeft > 0 else { return 0 }
        return Int((secondsLeft / secondsPerDay).rounded(.up))
    }

    /// Hashtags searched at or before this date have left the window.
    static func cutoff(now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: -days, to: now) ?? now
    }

    private static func expiry(of addDate: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: days, to: addDate) ?? addDate
    }
}
