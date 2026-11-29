import Foundation
import Observation

@MainActor
@Observable
final class SavedHashtagsViewModel {
    private enum Strings {
        static let savedCount = "Saved: %d".localized()
        static let oneDayLeft = "1 day left".localized()
        static let daysLeft = "%d days left".localized()
    }

    @ObservationIgnored private let repository: any HashtagRepositoryProtocol
    @ObservationIgnored private let now: () -> Date

    private(set) var rows: [SavedHashtagRow] = []

    init(repository: any HashtagRepositoryProtocol, now: @escaping () -> Date = Date.init) {
        self.repository = repository
        self.now = now
    }

    var savedCountText: String {
        String(format: Strings.savedCount, rows.count)
    }

    func load() {
        let currentDate = now()
        rows = repository.savedHashtags()
            .filter { daysLeft(for: $0, now: currentDate) > 0 }
            .sorted { $0.searchDate > $1.searchDate }
            .map { SavedHashtagRow(title: $0.title, timeLeft: timeLeftText(daysLeft: daysLeft(for: $0, now: currentDate))) }
    }

    private func daysLeft(for hashtag: SavedHashtag, now: Date) -> Int {
        SavedHashtagWindow.daysLeft(addedOn: hashtag.searchDate, now: now)
    }

    private func timeLeftText(daysLeft: Int) -> String {
        daysLeft == 1 ? Strings.oneDayLeft : String(format: Strings.daysLeft, daysLeft)
    }
}
