import Testing
import Foundation
import os
@testable import PackTags
import ConnectedInsights

// swiftlint:disable:next large_tuple
private func makeCardPosts(_ posts: [(caption: String?, imageURL: String?, likes: Int?, comments: Int?)])
    throws -> [InstagramPost] {
    let json = posts.map { post -> [String: Any] in
        var fields: [String: Any] = [:]
        if let caption = post.caption { fields["caption"] = caption }
        if let imageURL = post.imageURL { fields["media_url"] = imageURL }
        if let likes = post.likes { fields["like_count"] = likes }
        if let comments = post.comments { fields["comments_count"] = comments }
        return fields
    }
    let data = try JSONSerialization.data(withJSONObject: json)
    return try JSONDecoder().decode([InstagramPost].self, from: data)
}

private extension SmartGViewModel {
    func search(_ hashtag: String) async {
        hashtagEntry = hashtag
        await submitSearch()
    }
}

private func makeThemeRepository() -> CoreDataThemeRepository {
    CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
}

// MARK: - SmartGViewModel

@MainActor
@Suite struct SmartGViewModelTests {

    @Test func opening_showsAnEmptyPool_withoutSearchingAnything() {
        let repository = SpyHashtagRepository()
        let sut = SmartGViewModel(gateway: StubHashtagGateway(posts: []), hashtagRepository: repository, clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        sut.loadRecentSearches()

        #expect(sut.cloudHashtags.isEmpty)
        #expect(sut.poolTitle == "Hashtags of the top posts")
        #expect(!sut.loading)
        #expect(repository.recorded.isEmpty)
    }

    @Test func search_fillsThePool() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea #sun"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.topHashtags.map(\.name) == ["#sea", "#sun"])
    }

    @Test func clearingTheEntry_emptiesThePool() async throws {
        let sut = try await makeSearchedSUT()

        sut.hashtagEntry = " "

        #expect(sut.cloudHashtags.isEmpty)
        #expect(!sut.hasSearched)
        #expect(sut.spokenSearchState == nil)
        #expect(sut.formatTip == nil)
        #expect(!sut.canCopyHashtags)
    }

    @Test func clearingTheEntry_letsTheSameHashtagBeSearchedAgain() async throws {
        let sut = try await makeSearchedSUT()
        sut.hashtagEntry = ""

        await sut.search("#travel")

        #expect(!sut.cloudHashtags.isEmpty)
    }

    @Test func search_ranksTheTopHashtags() async throws {
        let posts = try makeCardPosts([
            (caption: "#sea #sun", imageURL: "https://example.com/1.jpg", likes: 3, comments: 1),
            (caption: "#sea #sky", imageURL: nil, likes: 2, comments: 1),
            (caption: "#sea #sun", imageURL: "https://example.com/3.jpg", likes: 9, comments: 4)
        ])
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: posts), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.topHashtags.first == RankedHashtag(name: "#sea", postCount: 3))
        #expect(sut.topHashtags.count == 3)
        #expect(!sut.hasNoResults)
    }

    @Test func search_countsTheAnalyzedPosts() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea", nil, "#sun"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.analyzedPostCount == 3)
        #expect(sut.poolTitle == "Hashtags of the 3 top posts for #travel")
        #expect(sut.spokenSearchState == sut.poolTitle)
    }

    @Test func spokenPool_readsTheHashtagsThatCopyTakes() async throws {
        let clipboard = FakeClipboard()
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: Array(repeating: "#a #b #c #d #e #f #g", count: 6))),
            hashtagRepository: SpyHashtagRepository(), clipboard: clipboard, themeRepository: makeThemeRepository())
        #expect(sut.spokenPool == nil)

        await sut.search("#travel")
        sut.copyHashtags()

        #expect(clipboard.string == "#a #b #c #d #e")
        #expect(sut.spokenPool == "Hashtags of the 6 top posts for hashtag travel. "
            + "hashtag a, hashtag b, hashtag c, hashtag d, hashtag e")
    }

    @Test func poolTitle_usesTheSingularForOnePost() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.poolTitle == "Hashtags of the top post for #travel")
    }

    @Test func poolTitle_namesTheTypedHashtagWithoutItsSign() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea", "#sun"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())
        sut.hashtagEntry = "#beach"

        await sut.submitSearch()

        #expect(sut.poolTitle == "Hashtags of the 2 top posts for #beach")
    }

    @Test func cloudHashtags_describeEachHashtagWithItsPostCount() async throws {
        let captions = ["#a #b #c", "#a #b", "#a #b", "#a", "#a", "#a"]
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: captions)),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.cloudHashtags.map(\.name) == ["#a", "#b", "#c"])
        #expect(sut.cloudHashtags.first?.accessibilityLabel == "hashtag a, 6 posts")
        #expect(sut.cloudHashtags.map(\.prominence) == [1, 0.5, 1.0 / 6])
    }

    private func makeSearchedSUT(
        clipboard: FakeClipboard = FakeClipboard(),
        themeRepository: CoreDataThemeRepository = makeThemeRepository()
    ) async throws -> SmartGViewModel {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea #sun #sky", "#sea #sun", "#sea"])),
            hashtagRepository: SpyHashtagRepository(),
            clipboard: clipboard,
            themeRepository: themeRepository)
        await sut.search("#travel")
        return sut
    }

    @Test func saveSelectionInNewTheme_createsAThemeNamedAfterTheSearch() async throws {
        let themes = makeThemeRepository()
        let sut = try await makeSearchedSUT(themeRepository: themes)

        sut.saveSelectionInNewTheme()

        let saved = try #require(themes.fetchAll().first)
        #expect(saved.name == "#travel")
        #expect(saved.content == "#sea #sun")
        #expect(sut.savingToTheme.themes.map(\.id) == [saved.id])
        #expect(sut.savingToTheme.confirmation == "Saved in #travel")
    }

    @Test func saveSelection_addsTheChosenHashtagsToTheTheme() async throws {
        let themes = makeThemeRepository()
        let theme = try themes.add(name: "Voyage", content: "#beach", image: nil, thumbnail: nil)
        let sut = try await makeSearchedSUT(themeRepository: themes)

        sut.saveSelection(to: theme)

        #expect(themes.fetchAll().first?.content == "#beach #sea #sun")
    }

    @Test func search_preselectsAsManyTopHashtagsAsTheTopPostsUse() async throws {
        let clipboard = FakeClipboard()
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.copyHashtags()

        #expect(sut.selectedHashtagNames == ["#sea", "#sun"])
        #expect(clipboard.string == "#sea #sun")
        #expect(sut.copyButtonTitle == "Copy 2 hashtags")
    }

    @Test func copyHashtags_copiesTheEditedSelectionInRankOrder() async throws {
        let clipboard = FakeClipboard()
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.toggleSelection(ofHashtagNamed: "#sky")
        sut.toggleSelection(ofHashtagNamed: "#sea")
        sut.copyHashtags()

        #expect(clipboard.string == "#sun #sky")
        #expect(sut.copyButtonTitle == "Copy 2 hashtags")
    }

    @Test func copyButtonTitle_usesTheSingularForOneSelectedHashtag() async throws {
        let sut = try await makeSearchedSUT()

        sut.toggleSelection(ofHashtagNamed: "#sun")

        #expect(sut.copyButtonTitle == "Copy 1 hashtag")
    }

    @Test func copyButton_asksToChooseHashtags_whenNoneIsSelected() async throws {
        let clipboard = FakeClipboard()
        clipboard.string = "kept"
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.toggleSelection(ofHashtagNamed: "#sea")
        sut.toggleSelection(ofHashtagNamed: "#sun")
        sut.copyHashtags()

        #expect(!sut.canCopyHashtags)
        #expect(sut.copyButtonTitle == "Choose hashtags")
        #expect(clipboard.string == "kept")
    }

    @Test func copyButtonTitlesInEveryState_holdTheLongestTitleSoTheButtonKeepsOneWidth() async throws {
        let sut = try await makeSearchedSUT()

        #expect(sut.copyButtonTitlesInEveryState == ["Choose hashtags", "Copy 1 hashtag", "Copy 3 hashtags"])
    }

    @Test func toggleSelection_selectsThenDeselectsATag() async throws {
        let sut = try await makeSearchedSUT()

        sut.toggleSelection(ofHashtagNamed: "#sky")
        #expect(sut.cloudHashtags.filter(\.isSelected).map(\.name) == ["#sea", "#sun", "#sky"])

        sut.toggleSelection(ofHashtagNamed: "#sky")
        #expect(sut.cloudHashtags.filter(\.isSelected).map(\.name) == ["#sea", "#sun"])
    }

    @Test func newSearch_replacesTheEditedSelectionWithItsOwnPreselection() async throws {
        let sut = try await makeSearchedSUT()
        sut.toggleSelection(ofHashtagNamed: "#sky")

        sut.hashtagEntry = "#beach"
        await sut.submitSearch()

        #expect(sut.selectedHashtagNames == ["#sea", "#sun"])
    }

    @Test func copyHashtags_leavesTheClipboard_whenThereIsNothingToCopy() {
        let clipboard = FakeClipboard()
        clipboard.string = "kept"
        let sut = SmartGViewModel(
            gateway: UnavailableConnectedInsightsGateway(),
            hashtagRepository: SpyHashtagRepository(),
            clipboard: clipboard,
            themeRepository: makeThemeRepository())

        sut.copyHashtags()

        #expect(!sut.canCopyHashtags)
        #expect(clipboard.string == "kept")
    }

    @Test func search_showsTheConnectionFailure_whenOffline() async {
        let sut = SmartGViewModel(
            gateway: ThrowingGateway(error: InstagramGraphServiceError.networkError(URLError(.notConnectedToInternet))),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.failure == .connection)
        #expect(!sut.hasNoResults)
        #expect(!sut.loading)
        #expect(sut.spokenSearchState == "Couldn't load hashtags.\nCheck your connection and try again.")
    }

    private func makeSUT(failingWithGraphError body: String, askToLogIn: @escaping AskToLogIn = { _ in }) -> SmartGViewModel {
        SmartGViewModel(
            gateway: ThrowingGateway(error: InstagramGraphServiceError.graphHTTPError(statusCode: 400, body: body)),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository(),
            askToLogIn: askToLogIn)
    }

    private let expiredToken = #"{"error":{"type":"OAuthException","code":190}}"#

    @Test func search_whenTheServerFails_offersToRetry_insteadOfNoResults() async {
        let sut = makeSUT(failingWithGraphError: "")

        await sut.search("#travel")

        #expect(sut.failure == .other)
        #expect(sut.failure?.recoveryTitle == "Retry")
        #expect(!sut.hasNoResults)
        #expect(!sut.loading)
        #expect(sut.spokenSearchState == "Instagram couldn't answer.\nTry again later.")
    }

    @Test func search_whenTheHashtagIsUnknown_showsNoResults() async {
        let sut = makeSUT(failingWithGraphError: #"{"error":{"type":"OAuthException","code":24}}"#)

        await sut.search("#travelll")

        #expect(sut.failure == nil)
        #expect(sut.hasNoResults)
        #expect(sut.spokenSearchState == "Oops! Could not find hashtags.\nCheck your entry.")
    }

    @Test func search_whenTheSessionExpired_asksToLogInAgain() async {
        var logInRequests = 0
        let sut = makeSUT(failingWithGraphError: expiredToken) { _ in logInRequests += 1 }

        await sut.search("#travel")
        #expect(sut.failure == .sessionExpired)
        #expect(sut.failure?.recoveryTitle == "Log in again")
        #expect(sut.failureMessage == "Your Facebook session has expired.\nLog in again to continue.")

        await sut.recoverFromFailure()
        #expect(logInRequests == 1)
    }

    @Test func recoverFromFailure_whenTheServerFailed_retriesWithoutAskingToLogIn() async {
        var logInRequests = 0
        let sut = makeSUT(failingWithGraphError: "") { _ in logInRequests += 1 }
        await sut.search("#travel")

        await sut.recoverFromFailure()

        #expect(logInRequests == 0)
        #expect(sut.failure == .other)
    }

    @Test func clearEntry_emptiesTheField() {
        let sut = makeSUT(failingWithGraphError: "")
        sut.hashtagEntry = "travel"

        sut.clearEntry()

        #expect(sut.hashtagEntry.isEmpty)
    }

    @Test func submitSearch_startsOncePerDistinctHashtag() async {
        let sut = SmartGViewModel(
            gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())
        let sameHashtagWithoutHashSign = "sea"

        sut.hashtagEntry = "#sea"
        #expect(await sut.submitSearch() == .started)
        #expect(await sut.submitSearch() == .ignored)

        sut.hashtagEntry = sameHashtagWithoutHashSign
        #expect(await sut.submitSearch() == .ignored)
    }

    @Test func submitSearch_recordsANewEntryAsTyped_exactlyOnce() async {
        let store = SpyHashtagRepository()
        let sut = SmartGViewModel(
            gateway: EmptyHashtagGateway(), hashtagRepository: store, clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        sut.hashtagEntry = "#sea"
        await sut.submitSearch()
        await sut.submitSearch()

        #expect(store.recorded == ["#sea"])
    }

    @Test func submitSearch_trimsSpacesAroundTheEntry() async {
        let gateway = DelayedRecordingGateway(slowHashtag: "")
        let store = SpyHashtagRepository()
        let sut = SmartGViewModel(gateway: gateway, hashtagRepository: store, clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        sut.hashtagEntry = "  #sea \n"
        #expect(await sut.submitSearch() == .started)

        #expect(gateway.requested == ["sea"])
        #expect(store.recorded == ["#sea"])
    }

    @Test func submitSearch_ignoresABlankEntry_insteadOfSavingAnEmptyHashtag() async {
        let store = SpyHashtagRepository()
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: store, clipboard: FakeClipboard(), themeRepository: makeThemeRepository())
        sut.hashtagEntry = "#sea"
        await sut.submitSearch()

        sut.hashtagEntry = "  # "
        #expect(await sut.submitSearch() == .ignored)
        #expect(store.recorded == ["#sea"])
    }

    @Test func submitSearch_showsTheSearchAmongTheRecentSearches() async {
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        sut.hashtagEntry = "#sea"
        await sut.submitSearch()

        #expect(sut.recentSearches.rows.map(\.title) == ["#sea"])
        #expect(sut.recentSearches.weeklyQuotaText == "29 searches left this week")
    }

    @Test(arguments: [
        InstagramGraphServiceError.networkError(URLError(.notConnectedToInternet)),
        InstagramGraphServiceError.graphHTTPError(statusCode: 400, body: #"{"error":{"code":190}}"#)
    ])
    func aSearchThatNeverHappened_usesNoWeeklySearch(error: InstagramGraphServiceError) async {
        let sut = SmartGViewModel(
            gateway: ThrowingGateway(error: error), hashtagRepository: SpyHashtagRepository(),
            clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#sea")

        #expect(sut.recentSearches.rows.isEmpty)
        #expect(sut.recentSearches.weeklyQuotaText == "30 searches left this week")
    }

    @Test(arguments: [
        InstagramGraphServiceError.networkError(URLError(.timedOut)),
        InstagramGraphServiceError.graphHTTPError(statusCode: 400, body: #"{"error":{"code":24}}"#)
    ])
    func aFailedSearchInstagramMayHaveCounted_usesAWeeklySearch(error: InstagramGraphServiceError) async {
        let sut = SmartGViewModel(
            gateway: ThrowingGateway(error: error), hashtagRepository: SpyHashtagRepository(),
            clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#sea")

        #expect(sut.recentSearches.weeklyQuotaText == "29 searches left this week")
    }

    @Test func searchAgain_runsTheSearchForThatRecentHashtag() async {
        let gateway = DelayedRecordingGateway(slowHashtag: "")
        let sut = SmartGViewModel(gateway: gateway, hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.searchAgain("#sea")

        #expect(gateway.requested == ["sea"])
    }

    @Test func newerSearchWins_whenAnEarlierSlowSearchCompletesLater() async {
        let gateway = DelayedRecordingGateway(slowHashtag: "slow")
        let sut = SmartGViewModel(gateway: gateway, hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository(), searchTimeout: 5)

        sut.hashtagEntry = "slow"
        async let slowSearch = sut.submitSearch()
        await waitUntilTheGatewayReceivesARequest(gateway)

        sut.hashtagEntry = "fast"
        await sut.submitSearch()
        #expect(sut.topHashtags.map(\.name) == ["#fast"])

        _ = await slowSearch
        #expect(sut.topHashtags.map(\.name) == ["#fast"])
        #expect(!sut.loading)
        #expect(gateway.requested.contains("slow"))
        #expect(gateway.requested.contains("fast"))
    }

    @Test func cancelledSearch_stopsLoading_andCanBeStartedAgain() async {
        let gateway = DelayedRecordingGateway(slowHashtag: "slow")
        let sut = SmartGViewModel(gateway: gateway, hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository(), searchTimeout: 5)
        sut.hashtagEntry = "slow"
        let search = Task { await sut.submitSearch() }
        await waitUntilTheGatewayReceivesARequest(gateway)

        search.cancel()
        _ = await search.value

        #expect(!sut.loading)
        #expect(sut.failure == nil)
        #expect(await sut.submitSearch() == .started)
    }

    @Test func emptyResult_showsNoResults_notTheConnectionFailure() async {
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(!sut.loading)
        #expect(sut.failure == nil)
        #expect(sut.hasNoResults)
    }

    @Test func formatTip_namesTheFormatLeadingTheTopPosts() async throws {
        let posts = try makeSummaryPosts([
            SummaryPostFixture(caption: "#sea #sun", mediaType: "VIDEO"),
            SummaryPostFixture(caption: "#sea #sun #sky", mediaType: "VIDEO"),
            SummaryPostFixture(caption: "#sea", mediaType: "IMAGE")
        ])
        let sut = SmartGViewModel(gateway: StubHashtagGateway(posts: posts), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.formatTip == FormatTip(text: "Videos lead the top posts", systemImageName: "play.rectangle"))
    }

    @Test func formatTip_isMissing_whenThePostsHaveNoMediaType() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea #sun", "#sea"])),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.formatTip == nil)
    }

    @Test func formatTip_isMissing_whenTheSearchFindsNoPosts() async {
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(sut.formatTip == nil)
    }

    private func waitUntilTheGatewayReceivesARequest(_ gateway: DelayedRecordingGateway) async {
        await waitUntil { !gateway.requested.isEmpty }
    }
}

// MARK: - RecentSearchesViewModel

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

private struct StubHashtagGateway: ConnectedInsightsGatewayProtocol, @unchecked Sendable {
    let posts: [InstagramPost]
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { posts }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }
}

final class FakeClipboard: ClipboardProtocol {
    var string: String?
}

private final class SpyHashtagRepository: HashtagRepositoryProtocol {
    private(set) var recorded: [String] = []
    var saved: [SavedHashtag] = []
    func recordSearch(_ hashtag: String) {
        recorded.append(hashtag)
        saved.append(SavedHashtag(title: hashtag, searchDate: Date()))
    }
    func savedHashtags() -> [SavedHashtag] { saved }
}

private final class DelayedRecordingGateway: ConnectedInsightsGatewayProtocol, @unchecked Sendable {
    private let requestedLog = OSAllocatedUnfairLock(initialState: [String]())
    private let slowHashtag: String
    private let slowDelay: Duration

    var requested: [String] { requestedLog.withLock { $0 } }

    init(slowHashtag: String, slowDelay: Duration = .milliseconds(100)) {
        self.slowHashtag = slowHashtag
        self.slowDelay = slowDelay
    }

    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }

    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] {
        requestedLog.withLock { $0.append(searchedHashtag) }
        if searchedHashtag == slowHashtag { try? await Task.sleep(for: slowDelay) }
        return (try? makePosts(captions: ["#\(searchedHashtag)"])) ?? []
    }
}

private struct EmptyHashtagGateway: ConnectedInsightsGatewayProtocol {
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }
}

private struct ThrowingGateway: ConnectedInsightsGatewayProtocol {
    let error: Error
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { throw error }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }
}

@MainActor @Suite struct SaveToThemeViewModelTests {
    private let hashtags = ["#sea", "#sun"]

    @Test func save_appendsOnlyTheHashtagsTheThemeLacks() throws {
        let themes = makeThemeRepository()
        let theme = try themes.add(name: "Voyage", content: "#sun #beach", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, to: theme)

        #expect(themes.fetchAll().first?.content == "#sun #beach #sea")
        #expect(sut.confirmation == "Saved in Voyage")
    }

    @Test func save_skipsHashtagsAlreadyStoredInAnotherTheme() throws {
        let themes = makeThemeRepository()
        try themes.add(name: "Mer", content: "#sea", image: nil, thumbnail: nil)
        let target = try themes.add(name: "Ciel", content: "#cloud", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, to: target)

        #expect(themes.fetchAll().first { $0.id == target.id }?.content == "#cloud #sun")
    }

    @Test func save_addsNoCopyOfAHashtagTheThemeHasWithOtherCapitals() throws {
        let themes = makeThemeRepository()
        let target = try themes.add(name: "Mer", content: "#Sea", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, to: target)

        #expect(themes.fetchAll().first?.content == "#Sea #sun")
    }

    @Test func saveInANewTheme_createsNothing_whenEveryHashtagIsAlreadyStored() throws {
        let themes = makeThemeRepository()
        try themes.add(name: "Voyage", content: "#sea #sun", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(themes.fetchAll().count == 1)
        #expect(sut.confirmation == "Already in your themes")
    }

    @Test func saveInANewTheme_whenTheSaveFails_saysSoInsteadOfConfirming() throws {
        let context = RefusingContext.inMemory()
        let sut = SaveToThemeViewModel(repository: CoreDataThemeRepository(context: context))
        context.refusesToSave = true

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(sut.hasFailed)
        #expect(sut.confirmation == "Couldn't save")
        #expect(sut.symbolName == "exclamationmark.circle")
        #expect(sut.themes.isEmpty)
    }

    @Test func savingAgainAfterAFailure_confirmsTheSave() throws {
        let context = RefusingContext.inMemory()
        let sut = SaveToThemeViewModel(repository: CoreDataThemeRepository(context: context))
        context.refusesToSave = true
        sut.save(hashtags, inNewThemeNamed: "#travel")
        context.refusesToSave = false

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(!sut.hasFailed)
        #expect(sut.confirmation == "Saved in #travel")
        #expect(sut.symbolName == "checkmark.circle")
    }

    @Test func savingNothingNewAfterAFailure_noLongerShowsTheFailure() throws {
        let context = RefusingContext.inMemory()
        let themes = CoreDataThemeRepository(context: context)
        let sut = SaveToThemeViewModel(repository: themes)
        context.refusesToSave = true
        sut.save(hashtags, inNewThemeNamed: "#travel")
        context.refusesToSave = false
        try themes.add(name: "Voyage", content: "#sea #sun", image: nil, thumbnail: nil)

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(!sut.hasFailed)
        #expect(sut.confirmation == "Already in your themes")
    }

    @Test func clearConfirmation_hidesTheConfirmation() throws {
        let sut = SaveToThemeViewModel(repository: makeThemeRepository())
        sut.save(hashtags, inNewThemeNamed: "#travel")

        sut.clearConfirmation()

        #expect(sut.confirmation == nil)
    }
}
