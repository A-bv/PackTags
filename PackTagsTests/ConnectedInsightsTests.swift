import Testing
import Foundation
import CoreGraphics
import os
@testable import PackTags
import ConnectedInsights

// MARK: - Fixtures

private func makeProfile(
    followers: Int? = nil,
    // swiftlint:disable:next large_tuple
    medias: [(likes: Int, comments: Int, reach: Int, impressions: Int, engagement: Int)]? = nil
) throws -> Profile {
    var profile: [String: Any] = ["id": "1", "username": "packtags"]
    if let followers { profile["followers_count"] = followers }
    if let medias {
        profile["media"] = ["data": medias.map { media in
            [
                "like_count": media.likes,
                "comments_count": media.comments,
                "caption": "#sun",
                "insights": ["data": [
                    ["name": "reach", "values": [["value": media.reach]]],
                    ["name": "views", "values": [["value": media.impressions]]],
                    ["name": "total_interactions", "values": [["value": media.engagement]]]
                ]]
            ]
        }]
    }
    let data = try JSONSerialization.data(withJSONObject: profile)
    return try JSONDecoder().decode(Profile.self, from: data)
}

private func makePosts(captions: [String?]) throws -> [InstagramPost] {
    let posts = captions.map { caption -> [String: Any] in
        caption.map { ["caption": $0] } ?? [:]
    }
    let data = try JSONSerialization.data(withJSONObject: posts)
    return try JSONDecoder().decode([InstagramPost].self, from: data)
}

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

private struct SummaryPostFixture {
    var caption: String?
    var mediaType: String?
}

private func makeSummaryPosts(_ fixtures: [SummaryPostFixture]) throws -> [InstagramPost] {
    let json = fixtures.map { fixture -> [String: Any] in
        var fields: [String: Any] = [:]
        if let caption = fixture.caption { fields["caption"] = caption }
        if let mediaType = fixture.mediaType { fields["media_type"] = mediaType }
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

// MARK: - ProfileDataTransformer

@Suite struct ProfileDataTransformerTests {

    @Test func transform_profileWithoutMedia_isNil() throws {
        let profile = try makeProfile()

        #expect(ProfileDataTransformer.transform(response: profile) == nil)
    }

    @Test func transform_sumsAndAveragesLikesAndComments() throws {
        let profile = try makeProfile(medias: [
            (likes: 10, comments: 2, reach: 100, impressions: 200, engagement: 12),
            (likes: 20, comments: 4, reach: 300, impressions: 400, engagement: 24)
        ])

        let model = try #require(ProfileDataTransformer.transform(response: profile))

        #expect(model.username == "packtags")
        #expect(model.totalLikes == 30)
        #expect(model.totalComments == 6)
        #expect(model.averageLikes == 15)
        #expect(model.averageComments == 3)
    }

    @Test func transform_exposesFollowersAndPerPostLikesAndComments() throws {
        let profile = try makeProfile(followers: 200, medias: [
            (likes: 10, comments: 2, reach: 100, impressions: 200, engagement: 12),
            (likes: 20, comments: 4, reach: 300, impressions: 400, engagement: 24)
        ])

        let model = try #require(ProfileDataTransformer.transform(response: profile))

        #expect(model.followersCount == 200)
        #expect(model.likesPerPost == [10, 20])
        #expect(model.commentsPerPost == [2, 4])
    }

    @Test func transform_rawInsights_exposesEngagementValuesUntouched() throws {
        let profile = try makeProfile(medias: [
            (likes: 1, comments: 1, reach: 100, impressions: 200, engagement: 12),
            (likes: 1, comments: 1, reach: 300, impressions: 400, engagement: 24)
        ])

        let model = try #require(ProfileDataTransformer.transform(
            response: profile, metric: .engagement, rawInsights: true))

        #expect(model.rates == [12, 24])
        #expect(model.averageRate == 18)
        #expect(model.maxRate == 24)
    }

    @Test func transform_computedRates_arePercentagesOfFollowers() throws {
        let profile = try makeProfile(followers: 200, medias: [
            (likes: 1, comments: 1, reach: 100, impressions: 200, engagement: 10),
            (likes: 1, comments: 1, reach: 300, impressions: 400, engagement: 30)
        ])

        let model = try #require(ProfileDataTransformer.transform(
            response: profile, metric: .engagement, rawInsights: false))

        #expect(model.rates == [5, 15])
    }

    @Test func transform_zeroDenominators_produceZeroRatesInsteadOfNaN() throws {
        let profile = try makeProfile(followers: 0, medias: [
            (likes: 1, comments: 1, reach: 0, impressions: 0, engagement: 10)
        ])

        let model = try #require(ProfileDataTransformer.transform(
            response: profile, metric: .reach, rawInsights: false))

        #expect(model.rates == [0])
    }
}

// MARK: - AverageMarkPlacement
@Suite struct AverageMarkPlacementTests {
    let labelSize = CGSize(width: 60, height: 16)
    let ratesToggleZone = CGRect(x: 90, y: -40, width: 56, height: 80)

    func placement(at fraction: Double, keepClear: CGRect = .null) -> AverageMarkPlacement {
        AverageMarkPlacement(fraction: fraction, labelSize: labelSize, distanceFromCenter: 81, gap: 8, keepClear: keepClear)
    }

    @Test func averageAtTheTop_sitsAboveTheRing() {
        #expect(placement(at: 0).offset == CGSize(width: 0, height: -89))
    }

    @Test func averageOnTheLeft_sitsBesideTheRing() {
        let offset = placement(at: 0.75, keepClear: ratesToggleZone).offset
        #expect(abs(offset.width + 111) < 0.001)
        #expect(abs(offset.height) < 0.001)
    }

    @Test func averageFacingTheRatesToggle_movesAboveIt() {
        let offset = placement(at: 0.25, keepClear: ratesToggleZone).offset
        #expect(abs(offset.width - 111) < 0.001)
        #expect(offset.height == -56)
    }

    @Test func averageBelowTheMiddleFacingTheRatesToggle_movesBelowIt() {
        #expect(placement(at: 0.3, keepClear: ratesToggleZone).offset.height == 56)
    }

    @Test func wideLabelOnTheLeft_staysOnScreen() {
        let placement = AverageMarkPlacement(
            fraction: 0.75, labelSize: CGSize(width: 120, height: 16), distanceFromCenter: 81, gap: 8,
            keepClear: ratesToggleZone, availableHalfWidth: 167.5)
        #expect(placement.offset.width == -107.5)
    }

    @Test func spaceKept_coversTheLabelBesideATallerToggle() {
        let tallZone = CGRect(x: 90, y: -90, width: 56, height: 180)
        #expect(placement(at: 0.25, keepClear: tallZone).farthestVerticalReach == 114)
        #expect(placement(at: 0.25).farthestVerticalReach == 97)
    }
}

// MARK: - GaugeComparison

@Suite struct GaugeComparisonTests {

    @Test func belowAverage_reportsRoundedMagnitudeAndDirection() {
        let comparison = GaugeComparison(value: 468, average: 498)

        #expect(comparison.direction == .below)
        #expect(comparison.magnitudePercent == 6)
    }

    @Test func aboveAverage_reportsRoundedMagnitudeAndDirection() {
        let comparison = GaugeComparison(value: 702, average: 498)

        #expect(comparison.direction == .above)
        #expect(comparison.magnitudePercent == 41)
    }

    @Test func equalToAverage_isInLine() {
        let comparison = GaugeComparison(value: 100, average: 100)

        #expect(comparison.direction == .inLine)
        #expect(comparison.magnitudePercent == 0)
    }

    @Test func differenceUnderHalfAPercent_roundsToInLine() {
        let comparison = GaugeComparison(value: 100, average: 100.4)

        #expect(comparison.direction == .inLine)
        #expect(comparison.magnitudePercent == 0)
    }

    @Test func zeroAverage_isInLineWithoutDividingByZero() {
        let comparison = GaugeComparison(value: 50, average: 0)

        #expect(comparison.direction == .inLine)
        #expect(comparison.magnitudePercent == 0)
    }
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
        #expect(sut.cloudHashtags.first?.accessibilityLabel == "#a, 6 posts")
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
        #expect(sut.themes.map(\.id) == [saved.id])
        #expect(sut.saveConfirmation == "Saved in #travel")
    }

    @Test func saveSelection_appendsOnlyTheHashtagsTheThemeLacks() async throws {
        let themes = makeThemeRepository()
        let theme = themes.add(name: "Voyage", content: "#sun #beach", image: nil, thumbnail: nil)
        let sut = try await makeSearchedSUT(themeRepository: themes)

        sut.saveSelection(to: theme)

        #expect(themes.fetchAll().first?.content == "#sun #beach #sea")
        #expect(sut.saveConfirmation == "Saved in Voyage")
    }

    @Test func saveSelection_skipsHashtagsAlreadyStoredInAnotherTheme() async throws {
        let themes = makeThemeRepository()
        themes.add(name: "Mer", content: "#sea", image: nil, thumbnail: nil)
        let target = themes.add(name: "Ciel", content: "#cloud", image: nil, thumbnail: nil)
        let sut = try await makeSearchedSUT(themeRepository: themes)

        sut.saveSelection(to: target)

        #expect(themes.fetchAll().first { $0.id == target.id }?.content == "#cloud #sun")
    }

    @Test func saveSelectionInNewTheme_createsNothing_whenEveryHashtagIsAlreadyStored() async throws {
        let themes = makeThemeRepository()
        themes.add(name: "Voyage", content: "#sea #sun", image: nil, thumbnail: nil)
        let sut = try await makeSearchedSUT(themeRepository: themes)

        sut.saveSelectionInNewTheme()

        #expect(themes.fetchAll().count == 1)
        #expect(sut.saveConfirmation == "Already in your themes")
    }

    @Test func clearSaveConfirmation_hidesTheConfirmation() async throws {
        let sut = try await makeSearchedSUT()
        sut.saveSelectionInNewTheme()

        sut.clearSaveConfirmation()

        #expect(sut.saveConfirmation == nil)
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

        #expect(sut.couldNotReachInstagram)
        #expect(!sut.hasNoResults)
        #expect(!sut.loading)
    }

    @Test func search_whenServerRejectsHashtag_showsNoResultsNotConnectionFailure() async {
        let sut = SmartGViewModel(
            gateway: ThrowingGateway(error: InstagramGraphServiceError.graphHTTPError(statusCode: 400, body: "")),
            hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(!sut.couldNotReachInstagram)
        #expect(sut.hasNoResults)
        #expect(!sut.loading)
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
            gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: store, clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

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
        let sut = SmartGViewModel(gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: store, clipboard: FakeClipboard(), themeRepository: makeThemeRepository())
        sut.hashtagEntry = "#sea"
        await sut.submitSearch()

        sut.hashtagEntry = "  # "
        #expect(await sut.submitSearch() == .ignored)
        #expect(store.recorded == ["#sea"])
    }

    @Test func submitSearch_showsTheSearchAmongTheRecentSearches() async {
        let sut = SmartGViewModel(gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        sut.hashtagEntry = "#sea"
        await sut.submitSearch()

        #expect(sut.recentSearches.rows.map(\.title) == ["#sea"])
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

    @Test func emptyResult_showsNoResults_notTheConnectionFailure() async {
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: SpyHashtagRepository(), clipboard: FakeClipboard(), themeRepository: makeThemeRepository())

        await sut.search("#travel")

        #expect(!sut.loading)
        #expect(!sut.couldNotReachInstagram)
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
        while gateway.requested.isEmpty { await Task.yield() }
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

// MARK: - TagCloudLayout

@Suite struct TagCloudLayoutTests {
    private let hashtags = ["#travel", "#wanderlust", "#explore", "#adventure", "#nature",
                            "#beach", "#mountains", "#sunset", "#trip", "#vacation"]
    private let widths: [CGFloat] = [120, 150, 110, 140, 100, 90, 130, 95, 70, 115]

    private func frames(width: CGFloat = 340, sizes: [CGSize]? = nil) -> [CGRect] {
        let sizes = sizes ?? widths.map { CGSize(width: $0, height: 36) }
        return TagCloudLayout.frames(
            for: sizes, seeds: hashtags.prefix(sizes.count).map(TagSeed.init(hashtag:)), width: width,
            spacing: 12, rowSpacing: 12, maxRowWidthShare: 0.78, maxVerticalOffset: 6)
    }

    @Test func frames_neverOverlap() {
        let frames = frames()
        for first in frames.indices {
            for second in frames.indices where second > first {
                #expect(!frames[first].intersects(frames[second]), "\(hashtags[first]) overlaps \(hashtags[second])")
            }
        }
    }

    @Test func frames_stayInsideTheCloudWidth() {
        for frame in frames() {
            #expect(frame.minX >= 0 && frame.maxX <= 340)
        }
    }

    @Test func frames_areTheSameForTheSameHashtags() {
        #expect(frames() == frames())
    }

    @Test func frames_fitATagWiderThanTheCloud() {
        let frame = frames(width: 300, sizes: [CGSize(width: 500, height: 36)])[0]

        #expect(frame.minX == 0 && frame.width == 300)
    }

    @Test func rows_wrapBeforeTheRowFillsTheWidth() {
        let sizes = [40, 40, 40].map { CGSize(width: $0, height: 30) }

        #expect(TagCloudLayout.rows(for: sizes, maxWidth: 100, spacing: 10).map(\.indices) == [[0, 1], [2]])
    }

    @Test func seed_isPinnedPerHashtag_unlikeHashValue_soTagsKeepTheirPlaceAcrossLaunches() {
        #expect(TagSeed(hashtag: "#travel").value == 3_996_516_458_361_874_566)
    }
}

// MARK: - TagCloudDrag

@Suite struct TagCloudDragTests {
    private let area = CGRect(x: 0, y: 0, width: 100, height: 100)
    private let restingFrame = CGRect(x: 40, y: 40, width: 20, height: 20)

    @Test func tags_startWhereTheLayoutPutThem() {
        let sut = TagCloudDrag()

        #expect(sut.offset(of: "#travel") == .zero)
        #expect(sut.stackingPosition(of: "#travel") == 0)
    }

    @Test func drag_movesTheTagByTheTranslation() {
        var sut = TagCloudDrag()

        sut.drag("#travel", by: CGSize(width: 10, height: -5), restingFrame: restingFrame, area: area)

        #expect(sut.offset(of: "#travel") == CGSize(width: 10, height: -5))
    }

    @Test func drag_keepsTheTagInsideTheCloud() {
        var sut = TagCloudDrag()

        sut.drag("#travel", by: CGSize(width: 500, height: -500), restingFrame: restingFrame, area: area)

        #expect(sut.offset(of: "#travel") == CGSize(width: 40, height: -40))
    }

    @Test func drag_reachesTheWholeWellAroundAShorterCloud() {
        var sut = TagCloudDrag()
        let well = CGRect(x: -10, y: -30, width: 120, height: 160)

        sut.drag("#travel", by: CGSize(width: 500, height: 500), restingFrame: restingFrame, area: well)

        #expect(sut.offset(of: "#travel") == CGSize(width: 50, height: 70))
    }

    @Test func aSecondDrag_startsFromWhereTheTagWasDropped() {
        var sut = TagCloudDrag()
        sut.drag("#travel", by: CGSize(width: 10, height: 0), restingFrame: restingFrame, area: area)
        sut.endDrag()

        sut.drag("#travel", by: CGSize(width: 5, height: 5), restingFrame: restingFrame, area: area)

        #expect(sut.offset(of: "#travel") == CGSize(width: 15, height: 5))
    }

    @Test func theLastDraggedTag_goesOverTheOthers() {
        var sut = TagCloudDrag()
        sut.drag("#travel", by: .zero, restingFrame: restingFrame, area: area)
        sut.endDrag()
        sut.drag("#beach", by: .zero, restingFrame: restingFrame, area: area)
        sut.endDrag()

        #expect(sut.stackingPosition(of: "#beach") > sut.stackingPosition(of: "#travel"))
        #expect(sut.stackingPosition(of: "#travel") > sut.stackingPosition(of: "#nature"))
    }
}

// MARK: - TopPostsSummary

@Suite struct TopPostsSummaryTests {

    @Test func hashtagsPerPost_isTheRoundedAverageHashtagCount() throws {
        let posts = try makePosts(captions: ["#a #b", "#a #b #c", nil])

        #expect(TopPostsSummary(posts: posts).hashtagsPerPost == 2)
    }

    @Test func mostCommonFormat_isTheMostFrequentMediaType() throws {
        let posts = try makeSummaryPosts([
            SummaryPostFixture(mediaType: "IMAGE"), SummaryPostFixture(mediaType: "IMAGE"),
            SummaryPostFixture(mediaType: "VIDEO"), SummaryPostFixture(mediaType: "REEL")
        ])

        #expect(TopPostsSummary(posts: posts).mostCommonFormat == .photos)
    }

    @Test func mostCommonFormat_breaksTiesInFavorOfVideosThenCarousels() throws {
        let photosAndCarousels = try makeSummaryPosts([
            SummaryPostFixture(mediaType: "IMAGE"), SummaryPostFixture(mediaType: "CAROUSEL_ALBUM")
        ])
        let everyFormatOnce = try makeSummaryPosts([
            SummaryPostFixture(mediaType: "IMAGE"), SummaryPostFixture(mediaType: "CAROUSEL_ALBUM"),
            SummaryPostFixture(mediaType: "VIDEO")
        ])

        #expect(TopPostsSummary(posts: photosAndCarousels).mostCommonFormat == .carousels)
        #expect(TopPostsSummary(posts: everyFormatOnce).mostCommonFormat == .videos)
    }

    @Test func noPosts_leaveEveryFactMissing() {
        let summary = TopPostsSummary(posts: [])

        #expect(summary.hashtagsPerPost == nil)
        #expect(summary.mostCommonFormat == nil)
    }
}

private struct StubHashtagGateway: ConnectedInsightsGatewayProtocol, @unchecked Sendable {
    let posts: [InstagramPost]
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() {}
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
    func reset() {}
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
    func reset() {}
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
    func reset() {}
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { throw error }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }
}

// MARK: - FacebookLoginViewModel

@MainActor
@Suite struct FacebookLoginViewModelTests {

    private final class FakeGateway: ConnectedInsightsGatewayProtocol {
        var setupTokens: [String] = []
        var resetCount = 0
        var setupError: Error?

        func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
        func setup(facebookToken: String) async throws {
            setupTokens.append(facebookToken)
            if let setupError { throw setupError }
        }
        func reset() { resetCount += 1 }
        func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
        func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
        func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
            throw ConnectedInsightsError.setupRequired
        }
    }

    private final class FakeSession: FacebookSessionServiceProtocol {
        var token = FacebookToken(tokenString: nil)
        var loginOutcome = FacebookLoginOutcome.loggedIn
        var duringLogIn: () -> Void = {}
        var resetCount = 0
        func currentToken() -> FacebookToken { token }
        func logIn(permissions: [String]) async -> FacebookLoginOutcome {
            duringLogIn()
            return loginOutcome
        }
        func resetSession() { resetCount += 1 }
    }

    private final class FakeSettings: AppSettingsProtocol {
        var hasSeenOnboarding = false
        var tipsAlertShown = false
        var tagsPerPack = 30
        var saveAndShuffle = false
        var keepPacksOrder = false
        var openInstagramAfterCopy = false
        var instagramUsername: String?
        var pressedFacebookLoginButton = false
        var setupInfoShown = false
    }

    @MainActor
    private final class FakeTracking: AppTrackingAuthorizerProtocol {
        var authorized: Bool
        private(set) var requestCount = 0
        private(set) var promptCount = 0
        init(authorized: Bool) { self.authorized = authorized }
        var isAuthorized: Bool { authorized }
        func requestIfNeeded() async -> Bool { requestCount += 1; return authorized }
        func promptOrOpenSettings() async { promptCount += 1 }
    }

    @Test func navigationActions_reachTheCoordinatorAndClearTheResult() {
        var events: [String] = []
        let (sut, _, _, _) = makeSUT(navigation: FacebookLoginNavigation(
            close: { events.append("close") },
            didConnect: { events.append("connected") },
            didFindExistingConnection: { events.append("existing") },
            showSetupInfo: { events.append("info") }))

        sut.showSetupInfo()
        sut.confirmConnected()
        sut.acknowledgeExistingConnection()
        sut.close()

        #expect(events == ["info", "connected", "existing", "close"])
        #expect(sut.result == nil)
    }

    private func makeSUT(
        token: FacebookToken = FacebookToken(tokenString: nil),
        setupError: Error? = nil,
        setupInfoShown: Bool = true,
        navigation: FacebookLoginNavigation = .ignored
        // swiftlint:disable:next large_tuple
    ) -> (sut: FacebookLoginViewModel, gateway: FakeGateway, session: FakeSession, settings: FakeSettings) {
        let gateway = FakeGateway()
        gateway.setupError = setupError
        let session = FakeSession()
        session.token = token
        let settings = FakeSettings()
        settings.setupInfoShown = setupInfoShown
        let sut = FacebookLoginViewModel(
            gateway: gateway, settings: settings, navigation: navigation,
            facebookSessionService: session, tracking: FakeTracking(authorized: false))
        return (sut, gateway, session, settings)
    }

    private let oauthError = InstagramGraphServiceError.graphHTTPError(
        statusCode: 400,
        body: #"{"error":{"message":"Invalid OAuth access token","type":"OAuthException","code":190}}"#)

    // MARK: setup info

    @Test func hasSeenSetupInfo_reflectsSettings() {
        let (seen, _, _, _) = makeSUT(setupInfoShown: true)
        #expect(seen.hasSeenSetupInfo)
        let (unseen, _, _, _) = makeSUT(setupInfoShown: false)
        #expect(!unseen.hasSeenSetupInfo)
    }

    // MARK: validateSetup

    @Test func validateSetup_connects_whenGatewaySucceeds() async {
        let (sut, gateway, _, _) = makeSUT(token: FacebookToken(tokenString: "token-123"))

        await sut.validateSetup()

        #expect(sut.result == .connected)
        #expect(gateway.setupTokens == ["token-123"])
    }

    @Test func validateSetup_sessionExpired_andResets_whenNoToken() async {
        let (sut, gateway, session, _) = makeSUT(token: FacebookToken(tokenString: nil))

        await sut.validateSetup()

        #expect(sut.result == .sessionExpired)
        #expect(gateway.setupTokens.isEmpty)
        #expect(session.resetCount == 1)
    }

    @Test func validateSetup_sessionExpired_andResets_onInvalidToken() async {
        let (sut, _, session, _) = makeSUT(token: FacebookToken(tokenString: "stale"), setupError: oauthError)

        await sut.validateSetup()

        #expect(sut.result == .sessionExpired)
        #expect(session.resetCount == 1)
    }

    @Test func validateSetup_fails_withoutResetting_onNonAuthError() async {
        let (sut, _, session, _) = makeSUT(
            token: FacebookToken(tokenString: "token-123"),
            setupError: InstagramGraphServiceError.instagramAccountNotFound)

        await sut.validateSetup()

        if case .failed = sut.result {} else { Issue.record("expected .failed, got \(String(describing: sut.result))") }
        #expect(session.resetCount == 0)
    }

    @Test func validateSetup_marksLoginAttempt_whenRequested() async {
        let (sut, _, _, settings) = makeSUT(token: FacebookToken(tokenString: "token-123"))

        await sut.validateSetup(markLoginAttempt: true)

        #expect(settings.pressedFacebookLoginButton)
    }

    @Test func validateSetup_flagsLogin_whenConnectedViaLoginAttempt() async {
        let (sut, _, _, _) = makeSUT(token: FacebookToken(tokenString: "token-123"))

        await sut.validateSetup(markLoginAttempt: true)

        #expect(sut.result == .connected)
        #expect(sut.connectedViaLogin)
    }

    @Test func validateSetup_doesNotFlagLogin_onPassiveRevalidation() async {
        let (sut, _, _, _) = makeSUT(token: FacebookToken(tokenString: "token-123"))

        await sut.validateSetup(markLoginAttempt: false)

        #expect(sut.result == .connected)
        #expect(!sut.connectedViaLogin)
    }

    // MARK: login spinner

    @Test func logIn_showsSpinnerWhileTheLoginRuns() async {
        let (sut, _, session, _) = makeSUT(token: FacebookToken(tokenString: "token-123"))
        var wasBusyDuringLogIn = false
        session.duringLogIn = { wasBusyDuringLogIn = sut.isBusy }

        await sut.logIn()

        #expect(wasBusyDuringLogIn)
        #expect(!sut.isBusy)
    }

    @Test func logIn_cancelled_hidesSpinnerAndLeavesNoResult() async {
        let (sut, _, session, _) = makeSUT()
        session.loginOutcome = .cancelled

        await sut.logIn()

        #expect(!sut.isBusy)
        #expect(sut.result == nil)
    }

    @Test func logIn_connectsAndFlagsLogin_onSuccess() async {
        let session = FakeSession()
        session.token = FacebookToken(tokenString: "token-123")
        let sut = FacebookLoginViewModel(
            gateway: FakeGateway(), settings: FakeSettings(), navigation: .ignored,
            facebookSessionService: session, tracking: FakeTracking(authorized: false))

        await sut.logIn()

        #expect(sut.result == .connected)
        #expect(sut.connectedViaLogin)
    }

    // MARK: reset

    @Test func resetFacebookSession_resetsSessionGatewayAndFlag() {
        let (sut, gateway, session, settings) = makeSUT()
        settings.pressedFacebookLoginButton = true

        sut.resetFacebookSession()

        #expect(session.resetCount == 1)
        #expect(gateway.resetCount == 1)
        #expect(!settings.pressedFacebookLoginButton)
    }

    // MARK: tracking (ATT)

    @Test func onAppear_promptsTracking_andValidatesWhenAuthorizedWithToken() async {
        let session = FakeSession()
        session.token = FacebookToken(tokenString: "token-123")
        let tracking = FakeTracking(authorized: true)
        let sut = FacebookLoginViewModel(
            gateway: FakeGateway(), settings: FakeSettings(), navigation: .ignored,
            facebookSessionService: session, tracking: tracking)

        await sut.onAppear()

        #expect(tracking.requestCount == 1)
        #expect(sut.isTrackingAuthorized)
        #expect(sut.result == .connected)
    }

    @Test func handleTrackingTap_routesToTheAuthorizer() async {
        let tracking = FakeTracking(authorized: false)
        let sut = FacebookLoginViewModel(
            gateway: FakeGateway(), settings: FakeSettings(), navigation: .ignored,
            facebookSessionService: FakeSession(), tracking: tracking)

        await sut.handleTrackingTap()

        #expect(tracking.promptCount == 1)
        #expect(!sut.isTrackingAuthorized)
    }

    @Test func logIn_failsOnError() async {
        let session = FakeSession()
        session.loginOutcome = .failed(oauthError)
        let sut = FacebookLoginViewModel(
            gateway: FakeGateway(), settings: FakeSettings(), navigation: .ignored,
            facebookSessionService: session, tracking: FakeTracking(authorized: false))

        await sut.logIn()

        if case .failed = sut.result {} else {
            Issue.record("expected .failed, got \(String(describing: sut.result))")
        }
    }
}

// MARK: - AnalyticsViewModel

@MainActor
@Suite struct AnalyticsViewModelTests {

    private final class StubGateway: ConnectedInsightsGatewayProtocol {
        let profile: Profile
        init(profile: Profile) { self.profile = profile }
        func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
        func setup(facebookToken: String) async throws {}
        func reset() {}
        func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
        func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
        func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile { profile }
    }

    private final class DelayedGateway: ConnectedInsightsGatewayProtocol {
        let profile: Profile
        let delay: Duration
        init(profile: Profile, delay: Duration) { self.profile = profile; self.delay = delay }
        func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
        func setup(facebookToken: String) async throws {}
        func reset() {}
        func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
        func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
        func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
            try await Task.sleep(for: delay)
            return profile
        }
    }

    private func makeSUT(profile: Profile) -> AnalyticsViewModel {
        AnalyticsViewModel(gateway: StubGateway(profile: profile))
    }

    @Test func load_timesOut_andFlagsError_whenTheRequestHangs() async throws {
        let sut = AnalyticsViewModel(
            gateway: DelayedGateway(profile: try twoPostProfile(), delay: .seconds(60)),
            loadTimeout: 0.05)

        await sut.load()

        #expect(sut.loadFailed == true)
        #expect(sut.profile == nil)
    }

    @Test func load_whenCancelled_doesNotMutateState() async throws {
        let sut = AnalyticsViewModel(
            gateway: DelayedGateway(profile: try twoPostProfile(), delay: .seconds(60)))

        let task = Task { await sut.load() }
        task.cancel()
        await task.value

        #expect(sut.profile == nil)
        #expect(sut.loadFailed == false)
    }

    private func twoPostProfile() throws -> Profile {
        try makeProfile(followers: 1000, medias: [
            (likes: 10, comments: 2, reach: 100, impressions: 200, engagement: 12),
            (likes: 20, comments: 4, reach: 300, impressions: 400, engagement: 24)
        ])
    }

    @Test func load_buildsOneBarPerPost() async throws {
        let sut = makeSUT(profile: try twoPostProfile())

        await sut.load()

        #expect(sut.profile != nil)
        #expect(sut.barChartData.count == 2)
        #expect(sut.barChartData.map(\.post) == ["1", "2"])
    }

    @Test func load_fillsOverviewWithFormattedAverages() async throws {
        let sut = makeSUT(profile: try twoPostProfile())

        await sut.load()

        let averageLikes = try #require(sut.transformedProfile?.averageLikes)
        let averageComments = try #require(sut.transformedProfile?.averageComments)
        #expect(sut.overviewSectionData[0].value == MetricFormatter.compact(averageLikes))
        #expect(sut.overviewSectionData[1].value == MetricFormatter.compact(averageComments))
    }

    @Test func load_withoutMedia_leavesDefaultsUntouched() async throws {
        let sut = makeSUT(profile: try makeProfile())

        await sut.load()

        #expect(sut.transformedProfile == nil)
        #expect(sut.overviewSectionData[0].value == "0")
        #expect(sut.barChartData.count == 1)
    }

    @Test func refreshFromCurrentProfile_withoutLoad_isNoOp() throws {
        let sut = makeSUT(profile: try twoPostProfile())

        sut.refreshFromCurrentProfile()

        #expect(sut.transformedProfile == nil)
        #expect(sut.barChartData.count == 1)
    }

    @Test func refreshFromCurrentProfile_afterMetricChange_recomputesFromMemory() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        sut.metric = .reach
        sut.refreshFromCurrentProfile()

        #expect(sut.metric == .reach)
        #expect(sut.barChartData.count == 2)
        #expect(sut.transformedProfile != nil)
    }

    // MARK: - Selection, gauge & display strings

    @Test func selectedRate_tracksTheSelectedBar() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.selectedPostId == 0)
        #expect(sut.selectedRate == 12)
        sut.selectPost(id: 1)
        #expect(sut.selectedRate == 24)
    }

    @Test func gaugeComparison_comparesSelectedRateToAverage() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.averageRate == 18)
        #expect(sut.maxRate == 24)
        #expect(sut.gaugeComparison.direction == .below)
        #expect(sut.gaugeComparison.magnitudePercent == 33)

        sut.selectPost(id: 1)
        #expect(sut.gaugeComparison.direction == .above)
        #expect(sut.gaugeComparison.magnitudePercent == 33)
    }

    @Test func selectedPostCaption_reflectsTheSelectedPost() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        let latest = sut.selectedPostCaption
        #expect(latest.contains(10.formatted()))
        #expect(latest.contains(2.formatted()))

        sut.selectPost(id: 1)
        let selected = sut.selectedPostCaption
        #expect(selected.contains(20.formatted()))
        #expect(selected.contains(4.formatted()))
        #expect(selected != latest)
    }

    @Test func overviewItems_areLabelledPerPost_forMultiplePosts() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.overviewItems.count == 2)
        #expect(sut.overviewItems.map(\.label) == ["Likes", "Comments"])
        #expect(sut.overviewItems.map(\.subtitle) == ["avg per post", "avg per post"])
        #expect(sut.overviewItems[0].value == sut.overviewSectionData[0].value)
    }

    @Test func overviewItems_useRawTitles_forASinglePost() async throws {
        let sut = makeSUT(profile: try makeProfile(followers: 100, medias: [
            (likes: 5, comments: 1, reach: 50, impressions: 80, engagement: 6)
        ]))
        await sut.load()

        #expect(sut.overviewItems[0].subtitle == " ")
        #expect(sut.overviewItems[0].label == sut.overviewSectionData[0].title)
    }

    @Test func profileSubtitle_showsHandleAndFollowers() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.profileSubtitle.contains("@packtags"))
        #expect(sut.profileSubtitle.contains(1000.formatted()))
    }

    @Test func profileSubtitle_isHandleOnly_withoutFollowers() async throws {
        let sut = makeSUT(profile: try makeProfile(medias: [
            (likes: 1, comments: 1, reach: 10, impressions: 10, engagement: 2)
        ]))
        await sut.load()

        #expect(sut.profileSubtitle == "@packtags")
    }

    @Test func metricSymbolName_givesEachMetricItsOwnIcon() throws {
        let sut = makeSUT(profile: try twoPostProfile())

        #expect(AnalyticsMetric.allCases.map(sut.metricSymbolName) == ["suit.heart.fill", "person.2.fill", "eye.fill"])
    }

    @Test func spokenRatesToggleHint_namesWhereTheToggleLeads() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()
        sut.selectMetric(.reach)

        #expect(sut.spokenRatesToggleHint == "Double-tap to switch to Engagement rate by reach.")
        sut.showValues(false)
        #expect(sut.spokenRatesToggleHint == "Double-tap to go back to Reach.")
    }

    @Test func info_givesTheFormulaInSeparatePartsAndWhyTheShownNumberMatters() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.info.title == "Engagement")
        #expect(sut.info.formulaParts.map(\.text) == ["likes", "+", "comments", "+", "saves", "+", "shares"])
        #expect(sut.info.formulaParts.map(\.kind) == [
            .icon(systemImageName: "suit.heart.fill"), .operation,
            .icon(systemImageName: "text.bubble.fill"), .operation,
            .icon(systemImageName: "bookmark.fill"), .operation,
            .icon(systemImageName: "paperplane.fill")])
        #expect(sut.info.message == "Reactions push the post up.")

        sut.showValues(false)
        #expect(sut.info.title == "Engagement rate")
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "followers", "×", "100"])

        sut.selectMetric(.reach)
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "reach", "×", "100"])
        #expect(sut.info.message == "Does it please those who see it?")

        sut.selectMetric(.views)
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "views", "×", "100"])

        sut.showValues(true)
        #expect(sut.info.title == "Views")
        #expect(sut.info.formulaParts.map(\.text) == ["Times the post was shown"])
    }

    @Test func gaugeTitle_namesThePostTheGaugeShows() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.gaugeTitle == "Latest post")

        sut.selectPost(id: 1)
        #expect(sut.gaugeTitle == "This post")
    }

    @Test func selectMetric_changesMetricAndRecomputes() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        let outcome = sut.selectMetric(.reach)

        #expect(outcome == .changed)
        #expect(sut.metric == .reach)
        #expect(sut.barChartData.count == 2)
    }

    @Test func selectMetric_reportsNoChange_whenAlreadyOnThatMetric() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.selectMetric(.engagement) == .alreadySelected)
    }

    @Test func performanceChart_isTheGaugeWithBars_forSeveralPosts() async throws {
        let sut = makeSUT(profile: try twoPostProfile())

        #expect(sut.performanceChart == nil)
        await sut.load()
        #expect(sut.performanceChart == .gaugeWithPostBars)
    }

    @Test func performanceChart_isTheSinglePostCircle_forOnePost() async throws {
        let sut = makeSUT(profile: try makeProfile(followers: 100, medias: [
            (likes: 5, comments: 1, reach: 50, impressions: 80, engagement: 6)
        ]))

        await sut.load()

        #expect(sut.performanceChart == .singlePostCircle)
    }

    @Test func gaugeTexts_describeTheSelectedPostAgainstTheAverage() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.gaugeFillFraction == 0.5)
        #expect(sut.gaugeAverageFraction == 0.75)
        #expect(sut.gaugeValueText == "12")
        #expect(sut.gaugeComparisonText == "33% below your average")
        #expect(sut.gaugeAverageMarkText == "avg 18")
        #expect(sut.gaugeChangeText == "33%")

        sut.selectPost(id: 1)
        #expect(sut.gaugeComparisonText == "33% above your average")
    }

    @Test func spokenHeader_namesTheAccountWithoutItsSign() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenProfile == "packtags, \(1000.formatted()) followers")
        #expect(sut.spokenMetricSelection == "Metric selection")
        #expect(sut.spokenInformationSection == "Information")
        #expect(sut.spokenFiguresSection == "Figures")
        #expect(sut.spokenPostSelectionSection == "Post selection")
        #expect(sut.spokenAveragesSection == "Averages")
        #expect(sut.spokenSelectThePost == "Selectable bar. Double-tap to see this post.")
    }

    @Test func spokenInfo_explainsTheCurrentMode() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenInfo == "Engagement equals likes + comments + saves + shares. Purpose: Reactions push the post up.")

        sut.showValues(false)
        #expect(sut.spokenInfo == "Engagement rate equals Engagement ÷ followers × 100. Purpose: Compares your posts over time.")
    }

    @Test func spokenGauge_readsTheMetricTheAverageThePostAndItsValue() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenGauge
            == "Metric: Engagement. Your average over the last 2 posts: 18. Selected post: Latest post. Value for Engagement: 12, 33% below your average")

        sut.selectPost(id: 1)
        #expect(sut.spokenGauge.contains("Selected post: 1 post before the latest"))

        sut.showValues(false)
        #expect(sut.spokenGauge.hasPrefix("Metric: Engagement rate. "))
        #expect(sut.spokenGauge.contains("Value for Engagement rate: "))
    }

    @Test func spokenPosition_countsThePostsBeforeTheLatest() async throws {
        let sut = makeSUT(profile: try twoPostProfile())

        #expect(sut.spokenPosition(ofPost: 0) == "Latest post")
        #expect(sut.spokenPosition(ofPost: 1) == "1 post before the latest")
        #expect(sut.spokenPosition(ofPost: 11) == "11 posts before the latest")
    }

    @Test func spokenBarValue_addsTheReactions_onlyForTheSelectedPost() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenBarValue(ofPost: sut.barChartData[0]) == "Value for Engagement: 12. Likes: 10. Comments: 2.")
        #expect(sut.spokenBarValue(ofPost: sut.barChartData[1]) == "Value for Engagement: 24")
    }

    @Test func overviewItems_speakTheirAveragePerPost() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.overviewItems.map(\.spokenLabel) == [
            "Likes, average per post: \(sut.overviewSectionData[0].value)",
            "Comments, average per post: \(sut.overviewSectionData[1].value)"])
    }

    @Test func bars_carryTheirRateText_andTheAverageLineHeight() async throws {
        let sut = makeSUT(profile: try twoPostProfile())

        await sut.load()

        #expect(sut.barChartData.map(\.rateText) == ["12", "24"])
        #expect(sut.averageBarHeight == BarChartPostModel.barHeight(rate: 18, maxRate: 24))
    }

    @Test func emptyStateMessage_isNil_whenPostsHaveRates() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.emptyStateMessage == nil)
    }
}

extension FacebookLoginNavigation {
    static var ignored: FacebookLoginNavigation {
        FacebookLoginNavigation(close: {}, didConnect: {}, didFindExistingConnection: {}, showSetupInfo: {})
    }
}
