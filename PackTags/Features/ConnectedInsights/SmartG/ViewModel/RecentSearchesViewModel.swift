import Foundation
import Observation

@MainActor
@Observable
final class RecentSearchesViewModel {
    private enum Strings {
        static let searchesLeft = "%d searches left this week".localized()
        static let oneSearchLeft = "1 search left this week".localized()
        static let noSearchesLeft = "No searches left this week".localized()
        static let oneDayLeft = "1 day left".localized()
        static let daysLeft = "%d days left".localized()
        static let previousSearches = "Previous searches".localized()
        static let shortDaysLeft = "%dd".localized()
    }

    @ObservationIgnored private let repository: any HashtagRepositoryProtocol
    @ObservationIgnored private let now: () -> Date

    private(set) var rows: [RecentSearchRow] = []

    init(repository: any HashtagRepositoryProtocol, now: @escaping () -> Date = Date.init) {
        self.repository = repository
        self.now = now
    }

    var weeklyQuotaText: String {
        switch searchesLeft {
        case 0: return Strings.noSearchesLeft
        case 1: return Strings.oneSearchLeft
        default: return String(format: Strings.searchesLeft, searchesLeft)
        }
    }

    var spokenSectionTitle: String {
        rows.isEmpty ? weeklyQuotaText : "\(Strings.previousSearches). \(weeklyQuotaText)"
    }

    private var searchesLeft: Int {
        max(SavedHashtagWindow.searchLimit - rows.count, 0)
    }

    func load() {
        let currentDate = now()
        rows = repository.savedHashtags()
            .filter { daysLeft(for: $0, now: currentDate) > 0 }
            .sorted { $0.searchDate > $1.searchDate }
            .map { row(for: $0, daysLeft: daysLeft(for: $0, now: currentDate)) }
    }

    private func daysLeft(for hashtag: SavedHashtag, now: Date) -> Int {
        SavedHashtagWindow.daysLeft(addedOn: hashtag.searchDate, now: now)
    }

    private func row(for hashtag: SavedHashtag, daysLeft: Int) -> RecentSearchRow {
        RecentSearchRow(
            title: hashtag.title,
            hashtag: hashtag.title.hasPrefix("#") ? hashtag.title : "#" + hashtag.title,
            shortTimeLeft: String(format: Strings.shortDaysLeft, daysLeft),
            timeLeft: daysLeft == 1 ? Strings.oneDayLeft : String(format: Strings.daysLeft, daysLeft))
    }
}
