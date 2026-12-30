import ConnectedInsights
import Foundation
import Testing
@testable import PackTags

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

    func makeSearchedSUT(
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

    private func waitUntilTheGatewayReceivesARequest(_ gateway: DelayedRecordingGateway) async {
        await waitUntil { !gateway.requested.isEmpty }
    }
}
