import Foundation
import Testing
@testable import PackTags

@MainActor
@Suite struct RecentSearchesViewModelTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)
    private let day: TimeInterval = 86_400

    private func makeSUT(saved: [SavedHashtag]) -> RecentSearchesViewModel {
        let repository = SpyHashtagRepository()
        repository.saved = saved
        let fixedNow = now
        return RecentSearchesViewModel(repository: repository, now: { fixedNow })
    }

    @Test func load_keepsOnlyHashtagsStillInsideTheWindow_newestFirst() {
        let sut = makeSUT(saved: [
            SavedHashtag(title: "#old", searchDate: now - 8 * day),
            SavedHashtag(title: "#recent", searchDate: now - 2 * day),
            SavedHashtag(title: "#new", searchDate: now - 60)
        ])

        sut.load()

        #expect(sut.rows.map(\.title) == ["#new", "#recent"])
    }

    @Test func load_writesTheDaysLeftRoundedUp() {
        let sut = makeSUT(saved: [
            SavedHashtag(title: "#new", searchDate: now - 60),
            SavedHashtag(title: "#leaving", searchDate: now - 6.5 * day)
        ])

        sut.load()

        #expect(sut.rows.map(\.timeLeft) == ["7 days left", "1 day left"])
        #expect(sut.rows.map(\.shortTimeLeft) == ["7d", "1d"])
    }

    @Test func load_showsEachSearchAsAHashtag_whateverWasTyped() {
        let sut = makeSUT(saved: [SavedHashtag(title: "sea", searchDate: now), SavedHashtag(title: "#sun", searchDate: now - 60)])

        sut.load()

        #expect(sut.rows.map(\.hashtag) == ["#sea", "#sun"])
        #expect(sut.rows.map(\.title) == ["sea", "#sun"])
    }

    @Test func weeklyQuotaText_countsOnlyTheHashtagsStillInsideTheWindow() {
        let sut = makeSUT(saved: [
            SavedHashtag(title: "#a", searchDate: now),
            SavedHashtag(title: "#b", searchDate: now - 9 * day)
        ])

        sut.load()

        #expect(sut.weeklyQuotaText == "29 searches left this week")
    }

    @Test func spokenSectionTitle_namesThePreviousSearchesOnlyWhenThereAreSome() {
        let sut = makeSUT(saved: [SavedHashtag(title: "#a", searchDate: now)])
        #expect(sut.spokenSectionTitle == "30 searches left this week")

        sut.load()

        #expect(sut.spokenSectionTitle == "Previous searches. 29 searches left this week")
    }

    @Test func weeklyQuotaText_usesTheSingular_whenOneSearchIsLeft() {
        let sut = makeSUT(saved: (1...29).map { SavedHashtag(title: "#tag\($0)", searchDate: now) })

        sut.load()

        #expect(sut.weeklyQuotaText == "1 search left this week")
    }

    @Test func weeklyQuotaText_saysNoSearchIsLeft_whenTheWeeklyLimitIsReached() {
        let sut = makeSUT(saved: (1...30).map { SavedHashtag(title: "#tag\($0)", searchDate: now) })

        sut.load()

        #expect(sut.weeklyQuotaText == "No searches left this week")
    }
}
