import Testing
import Foundation
@testable import PackTags

// MARK: - HashtagParser

@Suite struct HashtagParserTests {

    @Test func parse_extractsHashtagsAndIgnoresPlainText() {
        #expect(HashtagParser.parse("#sea #sun a day at #beach") == ["#sea", "#sun", "#beach"])
    }

    @Test func parse_excludesRightToLeftScriptHashtags() {
        #expect(HashtagParser.parse("#hello #שלום #مرحبا #world") == ["#hello", "#world"])
    }

    @Test func parse_returnsEmptyWhenNoHashtags() {
        #expect(HashtagParser.parse("just some words").isEmpty)
    }
}

// MARK: - SavedHashtagWindow

@Suite struct SavedHashtagWindowTests {
    private let searched = Date(timeIntervalSince1970: 1_000_000)
    private let day: TimeInterval = 86_400
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func daysLeft(after elapsed: TimeInterval) -> Int {
        SavedHashtagWindow.daysLeft(addedOn: searched, now: searched + elapsed, calendar: utc)
    }

    @Test func daysLeft_isSevenRightAfterTheSearch() {
        #expect(daysLeft(after: 60) == 7)
    }

    @Test func daysLeft_countsAStartedDayAsAFullOne_soAHashtagIsNotShownExpiredEarly() {
        #expect(daysLeft(after: 6.5 * day) == 1)
    }

    @Test func daysLeft_isZeroOnceTheWindowHasPassed() {
        #expect(daysLeft(after: 7 * day) == 0)
        #expect(daysLeft(after: 8 * day) == 0)
    }

    @Test func windowStart_isSevenDaysBeforeNow() {
        #expect(SavedHashtagWindow.windowStart(now: searched + 7 * day, calendar: utc) == searched)
    }
}

// MARK: - HashtagRanking

@Suite struct HashtagRankingTests {

    @Test func rank_ordersByNumberOfPostsUsingTheHashtag() {
        let ranked = HashtagRanking.rank(captions: ["#sea #sun", "#sea #sky", "#sea #sun"], limit: 10)

        #expect(ranked == [
            RankedHashtag(name: "#sea", postCount: 3),
            RankedHashtag(name: "#sun", postCount: 2),
            RankedHashtag(name: "#sky", postCount: 1)
        ])
    }

    @Test func rank_breaksTiesByName_soTheSameSearchGivesTheSameList() {
        let ranked = HashtagRanking.rank(captions: ["#zebra #apple #mango"], limit: 10)

        #expect(ranked.map(\.name) == ["#apple", "#mango", "#zebra"])
    }

    @Test func rank_countsAHashtagOncePerPost() {
        let ranked = HashtagRanking.rank(captions: ["#sea #sea #sea"], limit: 10)

        #expect(ranked == [RankedHashtag(name: "#sea", postCount: 1)])
    }

    @Test func rank_mergesCaseVariants() {
        let ranked = HashtagRanking.rank(captions: ["#Travel", "#travel", "#TRAVEL"], limit: 10)

        #expect(ranked == [RankedHashtag(name: "#travel", postCount: 3)])
    }

    @Test func rank_keepsOnlyTheLimit_andSkipsPostsWithoutCaption() {
        let ranked = HashtagRanking.rank(captions: ["#a #b #c", nil, "#a #b"], limit: 2)

        #expect(ranked.map(\.name) == ["#a", "#b"])
    }
}

// MARK: - TagPackFormatter

@Suite struct TagPackFormatterTests {

    @Test func packs_chunksTagsIntoGroupsOfRequestedSize() {
        let packs = TagPackFormatter.packs(from: "#a #b #c #d", tagsPerPack: 2)
        #expect(packs == ["#a #b", "#c #d"])
    }

    @Test func packs_lastPackKeepsRemainder() {
        let packs = TagPackFormatter.packs(from: "#a #b #c", tagsPerPack: 2)
        #expect(packs == ["#a #b", "#c"])
    }

    @Test func packs_ofAnEmptyText_areNone() {
        #expect(TagPackFormatter.packs(from: "", tagsPerPack: 2).isEmpty)
    }

    @Test func format_joinsPacksWithBlankLine() {
        let formatted = TagPackFormatter.format("#a #b #c", tagsPerPack: 2)
        #expect(formatted == "#a #b\n\n#c")
    }
}

// MARK: - TagDeduplicator

@Suite @MainActor struct TagDeduplicatorTests {

    private func makeRepository() -> CoreDataThemeRepository {
        CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
    }

    @Test func sanitize_removesDuplicateTagsWithinInput() {
        let sut = TagDeduplicator(repository: makeRepository())

        let result = sut.sanitize(rawText: "#a #a #b some text #b", currentThemeContent: nil, shuffle: false)

        #expect(result == "#a #b")
    }

    @Test func sanitize_keepsTheFirstSpellingOfTagsThatDifferOnlyInCase() {
        let sut = TagDeduplicator(repository: makeRepository())

        let result = sut.sanitize(rawText: "#Sun #sun #SUN #beach", currentThemeContent: nil, shuffle: false)

        #expect(result == "#Sun #beach")
    }

    @Test func sanitize_removesTagsAlreadyStoredInOtherThemes() throws {
        let repository = makeRepository()
        try repository.add(name: nil, content: "#stored", image: nil, thumbnail: nil)
        let sut = TagDeduplicator(repository: repository)

        let result = sut.sanitize(rawText: "#stored #fresh", currentThemeContent: nil, shuffle: false)

        #expect(result == "#fresh")
    }

    @Test func sanitize_removesTagsStoredInAnotherThemeWithOtherCapitals() throws {
        let repository = makeRepository()
        try repository.add(name: nil, content: "#Paris", image: nil, thumbnail: nil)
        let sut = TagDeduplicator(repository: repository)

        let result = sut.sanitize(rawText: "#paris #fresh", currentThemeContent: nil, shuffle: false)

        #expect(result == "#fresh")
    }

    @Test func sanitize_keepsATagOfTheCurrentThemeWhoseCapitalsChanged() throws {
        let repository = makeRepository()
        let currentTheme = try repository.add(name: nil, content: "#Paris", image: nil, thumbnail: nil)
        let sut = TagDeduplicator(repository: repository)

        let result = sut.sanitize(rawText: "#paris", currentThemeContent: currentTheme.content, shuffle: false)

        #expect(result == "#paris")
    }

    @Test func sanitize_keepsTagsBelongingToTheCurrentTheme() throws {
        let repository = makeRepository()
        let currentTheme = try repository.add(name: nil, content: "#mine #also", image: nil, thumbnail: nil)
        try repository.add(name: nil, content: "#stored", image: nil, thumbnail: nil)
        let sut = TagDeduplicator(repository: repository)

        let result = sut.sanitize(rawText: "#mine #also #stored #fresh", currentThemeContent: currentTheme.content, shuffle: false)

        #expect(result == "#mine #also #fresh")
    }

    @Test func sanitize_shuffle_preservesTheTagSet() {
        let sut = TagDeduplicator(repository: makeRepository())

        let result = sut.sanitize(rawText: "#a #b #c #d", currentThemeContent: nil, shuffle: true)

        #expect(Set(result.components(separatedBy: " ")) == Set(["#a", "#b", "#c", "#d"]))
    }
}
