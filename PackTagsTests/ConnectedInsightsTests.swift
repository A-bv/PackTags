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
    var likes: Int?
    var mediaType: String?
}

private func makeSummaryPosts(_ fixtures: [SummaryPostFixture]) throws -> [InstagramPost] {
    let json = fixtures.map { fixture -> [String: Any] in
        var fields: [String: Any] = [:]
        if let caption = fixture.caption { fields["caption"] = caption }
        if let likes = fixture.likes { fields["like_count"] = likes }
        if let mediaType = fixture.mediaType { fields["media_type"] = mediaType }
        return fields
    }
    let data = try JSONSerialization.data(withJSONObject: json)
    return try JSONDecoder().decode([InstagramPost].self, from: data)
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

    @Test func search_ranksTopHashtagsAndBuildsPostCards() async throws {
        let posts = try makeCardPosts([
            (caption: "#sea #sun", imageURL: "https://example.com/1.jpg", likes: 3, comments: 1),
            (caption: "#sea #sky", imageURL: nil, likes: 2, comments: 1),
            (caption: "#sea #sun", imageURL: "https://example.com/3.jpg", likes: 9, comments: 4)
        ])
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: posts), hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.topHashtags.first == RankedHashtag(name: "#sea", postCount: 3))
        #expect(sut.topHashtags.count == 3)
        #expect(sut.postCards.map(\.id) == [0, 2])
        #expect(!sut.hasNoResults)
    }

    @Test func search_countsTheAnalyzedPosts() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea", nil, "#sun"])),
            hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.analyzedPostCount == 3)
        #expect(sut.analyzedPostsText == "3 posts")
    }

    @Test func analyzedPostsText_usesTheSingularForOnePost() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea"])),
            hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.analyzedPostsText == "1 post")
    }

    @Test func cloudHashtags_describeEachHashtagWithItsPostCount() async throws {
        let captions = ["#a #b #c", "#a #b", "#a #b", "#a", "#a", "#a"]
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: captions)),
            hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.cloudHashtags.map(\.name) == ["#a", "#b", "#c"])
        #expect(sut.cloudHashtags.first?.accessibilityLabel == "#a, 6 posts")
    }

    private func makeSearchedSUT(clipboard: FakeClipboard = FakeClipboard()) async throws -> SmartGViewModel {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea #sun #sky", "#sea #sun", "#sea"])),
            hashtagRepository: SpyHashtagRepository(),
            clipboard: clipboard)
        await sut.loadDefaultFeed()
        return sut
    }

    @Test func copyHashtags_withoutSelection_copiesTheTopHashtagsOnOneLine() async throws {
        let clipboard = FakeClipboard()
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.copyHashtags()

        #expect(clipboard.string == "#sea #sun #sky")
        #expect(sut.copyButtonTitle == "Copy 3 hashtags")
    }

    @Test func copyHashtags_withSelection_copiesOnlyTheSelectedInRankOrder() async throws {
        let clipboard = FakeClipboard()
        let sut = try await makeSearchedSUT(clipboard: clipboard)

        sut.toggleSelection(ofHashtagNamed: "#sky")
        sut.toggleSelection(ofHashtagNamed: "#sea")
        sut.copyHashtags()

        #expect(clipboard.string == "#sea #sky")
        #expect(sut.copyButtonTitle == "Copy 2 selected")
    }

    @Test func copyButtonTitle_usesTheSingularForOneSelectedHashtag() async throws {
        let sut = try await makeSearchedSUT()

        sut.toggleSelection(ofHashtagNamed: "#sun")

        #expect(sut.copyButtonTitle == "Copy 1 selected")
    }

    @Test func toggleSelection_selectsThenDeselectsATag() async throws {
        let sut = try await makeSearchedSUT()

        sut.toggleSelection(ofHashtagNamed: "#sun")
        #expect(sut.cloudHashtags.filter(\.isSelected).map(\.name) == ["#sun"])

        sut.toggleSelection(ofHashtagNamed: "#sun")
        #expect(sut.cloudHashtags.allSatisfy { !$0.isSelected })
    }

    @Test func newSearch_clearsTheSelection() async throws {
        let sut = try await makeSearchedSUT()
        sut.toggleSelection(ofHashtagNamed: "#sea")

        sut.hashtagEntry = "#beach"
        await sut.submitSearch()

        #expect(sut.selectedHashtagNames.isEmpty)
    }

    @Test func copyHashtags_leavesTheClipboard_whenThereIsNothingToCopy() {
        let clipboard = FakeClipboard()
        clipboard.string = "kept"
        let sut = SmartGViewModel(
            gateway: UnavailableConnectedInsightsGateway(),
            hashtagRepository: SpyHashtagRepository(),
            clipboard: clipboard)

        sut.copyHashtags()

        #expect(!sut.canCopyHashtags)
        #expect(clipboard.string == "kept")
    }

    @Test func loadDefaultFeed_showsTheConnectionFailure_whenOffline() async {
        let sut = SmartGViewModel(
            gateway: ThrowingGateway(error: InstagramGraphServiceError.networkError(URLError(.notConnectedToInternet))),
            hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.couldNotReachInstagram)
        #expect(!sut.hasNoResults)
        #expect(!sut.loading)
    }

    @Test func search_whenServerRejectsHashtag_showsNoResultsNotConnectionFailure() async {
        let sut = SmartGViewModel(
            gateway: ThrowingGateway(error: InstagramGraphServiceError.graphHTTPError(statusCode: 400, body: "")),
            hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(!sut.couldNotReachInstagram)
        #expect(sut.hasNoResults)
        #expect(!sut.loading)
    }

    @Test func submitSearch_startsOncePerDistinctHashtag() async {
        let sut = SmartGViewModel(
            gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: SpyHashtagRepository())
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
            gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: store)

        sut.hashtagEntry = "#sea"
        await sut.submitSearch()
        await sut.submitSearch()

        #expect(store.recorded == ["#sea"])
    }

    @Test func submitSearch_trimsSpacesAroundTheEntry() async {
        let gateway = DelayedRecordingGateway(slowHashtag: "")
        let store = SpyHashtagRepository()
        let sut = SmartGViewModel(gateway: gateway, hashtagRepository: store)

        sut.hashtagEntry = "  #sea \n"
        #expect(await sut.submitSearch() == .started)

        #expect(gateway.requested == ["sea"])
        #expect(store.recorded == ["#sea"])
    }

    @Test func submitSearch_ignoresABlankEntry_insteadOfSavingAnEmptyHashtag() async {
        let store = SpyHashtagRepository()
        let sut = SmartGViewModel(gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: store)
        sut.hashtagEntry = "#sea"
        await sut.submitSearch()

        sut.hashtagEntry = "  # "
        #expect(await sut.submitSearch() == .ignored)
        #expect(store.recorded == ["#sea"])
    }

    @Test func submitSearch_showsTheSearchAmongTheRecentSearches() async {
        let sut = SmartGViewModel(gateway: UnavailableConnectedInsightsGateway(), hashtagRepository: SpyHashtagRepository())

        sut.hashtagEntry = "#sea"
        await sut.submitSearch()

        #expect(sut.recentSearches.rows.map(\.title) == ["#sea"])
        #expect(sut.recentSearches.weeklyQuotaText == "1 of 30 weekly searches used")
    }

    @Test func searchAgain_runsTheSearchForThatRecentHashtag() async {
        let gateway = DelayedRecordingGateway(slowHashtag: "")
        let sut = SmartGViewModel(gateway: gateway, hashtagRepository: SpyHashtagRepository())

        await sut.searchAgain("#sea")

        #expect(gateway.requested == ["sea"])
    }

    @Test func newerSearchWins_whenAnEarlierSlowSearchCompletesLater() async {
        let gateway = DelayedRecordingGateway(slowHashtag: "slow")
        let sut = SmartGViewModel(gateway: gateway, hashtagRepository: SpyHashtagRepository(), searchTimeout: 5)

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
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(!sut.loading)
        #expect(!sut.couldNotReachInstagram)
        #expect(sut.hasNoResults)
    }

    @Test func topPostFacts_describeHashtagsPerPostTypicalLikesAndTopFormat() async throws {
        let posts = try makeSummaryPosts([
            SummaryPostFixture(caption: "#sea #sun", likes: 1_200, mediaType: "VIDEO"),
            SummaryPostFixture(caption: "#sea #sun #sky", likes: 1_600, mediaType: "VIDEO"),
            SummaryPostFixture(caption: "#sea", likes: 900, mediaType: "IMAGE")
        ])
        let sut = SmartGViewModel(gateway: StubHashtagGateway(posts: posts), hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.topPostFacts.map(\.label) == ["Hashtags per post", "Typical likes", "Top format"])
        #expect(sut.topPostFacts.map(\.value) == ["2", "1.2K", "Videos"])
        #expect(sut.topPostFacts.map(\.systemImageName) == ["number", "heart", "play.rectangle"])
    }

    @Test func topPostFacts_leaveOutFactsWithoutData() async throws {
        let sut = SmartGViewModel(
            gateway: StubHashtagGateway(posts: try makePosts(captions: ["#sea #sun", "#sea"])),
            hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.topPostFacts.map(\.label) == ["Hashtags per post"])
    }

    @Test func topPostFacts_areEmpty_whenTheSearchFindsNoPosts() async {
        let sut = SmartGViewModel(gateway: EmptyHashtagGateway(), hashtagRepository: SpyHashtagRepository())

        await sut.loadDefaultFeed()

        #expect(sut.topPostFacts.isEmpty)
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

        #expect(sut.weeklyQuotaText == "1 of 30 weekly searches used")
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

// MARK: - TagBounceSimulation

@Suite struct TagBounceSimulationTests {
    private let bounds = CGSize(width: 100, height: 100)
    private let step = TagBounceSimulation.longestStep

    private func body(x: CGFloat, y: CGFloat = 40, width: CGFloat = 20, dx: CGFloat, dy: CGFloat = 0) -> TagBounceSimulation.Body {
        TagBounceSimulation.Body(frame: CGRect(x: x, y: y, width: width, height: 20), velocity: CGVector(dx: dx, dy: dy))
    }

    private func overlapArea(_ first: CGRect, _ second: CGRect) -> CGFloat {
        let overlap = first.intersection(second)
        return overlap.isNull ? 0 : overlap.width * overlap.height
    }

    @Test func tagsStartAtRest_andStayWhereTheyAre() {
        var simulation = TagBounceSimulation(restingFrames: [CGRect(x: 10, y: 10, width: 30, height: 20)], bounds: bounds)

        simulation.advance(by: step)

        #expect(simulation.isAtRest)
        #expect(simulation.bodies[0].frame.origin == CGPoint(x: 10, y: 10))
    }

    @Test func aKickedTag_slowsDownAndComesToRest() {
        var simulation = TagBounceSimulation(restingFrames: [CGRect(x: 40, y: 40, width: 20, height: 20)], bounds: bounds)

        simulation.kick(bodyAt: 0, with: CGVector(dx: TagBounceSimulation.kickSpeed, dy: 0))
        #expect(!simulation.isAtRest)
        for _ in 0..<60 { simulation.advance(by: step) }

        #expect(simulation.isAtRest)
    }

    @Test func aTagReachingTheRightEdge_bouncesBack() {
        var simulation = TagBounceSimulation(bodies: [body(x: 75, dx: 300)], bounds: bounds)

        simulation.advance(by: step)

        #expect(simulation.bodies[0].frame.maxX == 100)
        #expect(simulation.bodies[0].velocity.dx < 0)
    }

    @Test func aTagReachingTheTopEdge_bouncesBack() {
        var simulation = TagBounceSimulation(bodies: [body(x: 40, y: 1, dx: 0, dy: -60)], bounds: bounds)

        simulation.advance(by: step)

        #expect(simulation.bodies[0].frame.minY == 0)
        #expect(simulation.bodies[0].velocity.dy > 0)
    }

    @Test func twoTagsMeetingHeadOn_keepTheirGapAndExchangeVelocities() {
        var simulation = TagBounceSimulation(bodies: [body(x: 0, dx: 30), body(x: 27, dx: -30)], bounds: bounds)

        simulation.advance(by: step)

        let gap = simulation.bodies[1].frame.minX - simulation.bodies[0].frame.maxX
        #expect(abs(gap - TagBounceSimulation.minimumGap) < 0.000_1)
        #expect(overlapArea(simulation.bodies[0].frame, simulation.bodies[1].frame) == 0)
        #expect(simulation.bodies[0].velocity.dx < 0)
        #expect(simulation.bodies[1].velocity.dx == -simulation.bodies[0].velocity.dx)
    }

    @Test func aLongPause_isCappedToOneStep_soTagsCannotJumpOutOfTheWell() {
        var simulation = TagBounceSimulation(bodies: [body(x: 40, dx: 100)], bounds: bounds)

        simulation.advance(by: 10)

        #expect(abs(simulation.bodies[0].frame.minX - (40 + 100 * step)) < 0.000_1)
    }

    @Test func tagsStayInsideTheWell_afterRepeatedKicks() {
        let frames = (0..<6).map { CGRect(x: CGFloat($0 % 3) * 32, y: CGFloat($0 / 3) * 40, width: 30, height: 20) }
        let seeds = ["#a", "#b", "#c", "#d", "#e", "#f"].map(TagSeed.init(hashtag:))
        var simulation = TagBounceSimulation(restingFrames: frames, bounds: bounds)

        for kickNumber in 0..<24 {
            let kicked = kickNumber % seeds.count
            simulation.kick(bodyAt: kicked, with: TagBounceSimulation.kickVelocity(for: seeds[kicked], kickNumber: kickNumber))
            for _ in 0..<20 {
                simulation.advance(by: step)
                for body in simulation.bodies {
                    #expect(body.frame.minX >= 0 && body.frame.maxX <= bounds.width)
                    #expect(body.frame.minY >= 0 && body.frame.maxY <= bounds.height)
                }
            }
        }
    }

    @Test func kickVelocity_comesFromTheSeed_andTurnsWithEachKick() {
        let seed = TagSeed(hashtag: "#travel")
        let firstKick = TagBounceSimulation.kickVelocity(for: seed, kickNumber: 0)
        let speed = (firstKick.dx * firstKick.dx + firstKick.dy * firstKick.dy).squareRoot()

        #expect(firstKick == TagBounceSimulation.kickVelocity(for: seed, kickNumber: 0))
        #expect(firstKick != TagBounceSimulation.kickVelocity(for: seed, kickNumber: 1))
        #expect(abs(speed - TagBounceSimulation.kickSpeed) < 0.000_1)
    }
}

// MARK: - TagCloudMotion

@MainActor
@Suite struct TagCloudMotionTests {
    private let restingFrames = [
        "#sea": CGRect(x: 10, y: 10, width: 30, height: 20),
        "#sun": CGRect(x: 120, y: 60, width: 30, height: 20)
    ]
    private let bounds = CGSize(width: 200, height: 120)
    private let frame = 1.0 / 60

    private func preparedMotion() -> TagCloudMotion {
        let motion = TagCloudMotion()
        motion.prepare(restingFrames: restingFrames, bounds: bounds)
        return motion
    }

    @Test func prepare_leavesEveryTagStillAtItsRestingPlace() {
        let motion = preparedMotion()

        motion.advance(by: frame)

        #expect(!motion.isMoving)
        #expect(motion.offsets.values.allSatisfy { $0 == .zero })
    }

    @Test func kick_movesATagOnlyAfterAnInteraction_thenSettles() {
        let motion = preparedMotion()

        motion.kick("#sea")
        motion.advance(by: frame)

        #expect(motion.kickCount == 1)
        #expect(motion.offsets["#sea"] != .zero)
        for _ in 0..<150 { motion.advance(by: frame) }
        #expect(!motion.isMoving)
    }

    @Test func kick_ignoresAHashtagThatIsNotInTheCloud() {
        let motion = preparedMotion()

        motion.kick("#unknown")

        #expect(!motion.isMoving)
        #expect(motion.kickCount == 0)
    }

    @Test func prepare_withANewCloud_putsEveryTagBackAtRest() {
        let motion = preparedMotion()
        motion.kick("#sea")
        motion.advance(by: frame)

        motion.prepare(restingFrames: ["#beach": CGRect(x: 0, y: 0, width: 30, height: 20)], bounds: bounds)

        #expect(!motion.isMoving)
        #expect(motion.offsets.isEmpty)
    }
}

// MARK: - TopPostsSummary

@Suite struct TopPostsSummaryTests {

    @Test func hashtagsPerPost_isTheRoundedAverageHashtagCount() throws {
        let posts = try makePosts(captions: ["#a #b", "#a #b #c", nil])

        #expect(TopPostsSummary(posts: posts).hashtagsPerPost == 2)
    }

    @Test func typicalLikes_isTheMiddleLikeCount_forAnOddNumberOfPosts() throws {
        let posts = try makeSummaryPosts([
            SummaryPostFixture(likes: 10), SummaryPostFixture(likes: 300), SummaryPostFixture(likes: 20)
        ])

        #expect(TopPostsSummary(posts: posts).typicalLikes == 20)
    }

    @Test func typicalLikes_averagesTheTwoMiddleLikeCounts_forAnEvenNumberOfPosts() throws {
        let posts = try makeSummaryPosts([
            SummaryPostFixture(likes: 10), SummaryPostFixture(likes: 40),
            SummaryPostFixture(likes: 20), SummaryPostFixture(likes: 100), SummaryPostFixture()
        ])

        #expect(TopPostsSummary(posts: posts).typicalLikes == 30)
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
        #expect(summary.typicalLikes == nil)
        #expect(summary.mostCommonFormat == nil)
    }
}

// MARK: - HashtagPostCard

@Suite struct HashtagPostCardTests {

    @Test func cards_keepOnlyPostsWithAnImageAndBothCounts() throws {
        let posts = try makeCardPosts([
            (caption: "#sea", imageURL: "https://example.com/1.jpg", likes: 5, comments: 1),
            (caption: "#sun", imageURL: nil, likes: 5, comments: 1),
            (caption: "#sky", imageURL: "https://example.com/3.jpg", likes: nil, comments: 1)
        ])

        #expect(HashtagPostCard.cards(from: posts).map(\.id) == [0])
    }

    @Test func cards_keepEachPostsOwnHashtagCount_whenAnEarlierPostHasNoCaption() throws {
        let posts = try makeCardPosts([
            (caption: nil, imageURL: "https://example.com/1.jpg", likes: 2, comments: 1),
            (caption: "#cars #auto", imageURL: "https://example.com/2.jpg", likes: 4, comments: 3)
        ])

        #expect(HashtagPostCard.cards(from: posts).map(\.hashtagCount) == [nil, "2"])
    }

    @Test func cards_hideZeroCounts_andUseCompactNumbers() throws {
        let posts = try makeCardPosts([
            (caption: "#sea", imageURL: "https://example.com/1.jpg", likes: 1_200, comments: 0)
        ])

        let card = try #require(HashtagPostCard.cards(from: posts).first)
        #expect(card.likes == MetricFormatter.compact(1_200, noDecimal: true))
        #expect(card.comments == nil)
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

private final class FakeClipboard: ClipboardProtocol {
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
        var resetCount = 0
        func currentToken() -> FacebookToken { token }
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

    private func makeSUT(
        token: FacebookToken = FacebookToken(tokenString: nil),
        setupError: Error? = nil,
        setupInfoShown: Bool = true
        // swiftlint:disable:next large_tuple
    ) -> (sut: FacebookLoginViewModel, gateway: FakeGateway, session: FakeSession, settings: FakeSettings) {
        let gateway = FakeGateway()
        gateway.setupError = setupError
        let session = FakeSession()
        session.token = token
        let settings = FakeSettings()
        settings.setupInfoShown = setupInfoShown
        let sut = FacebookLoginViewModel(gateway: gateway, settings: settings, facebookSessionService: session)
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

    @Test func loginWillStart_showsSpinnerImmediately() {
        let (sut, _, _, _) = makeSUT()

        sut.loginWillStart()

        #expect(sut.isLoggingIn)
        #expect(sut.isBusy)
    }

    @Test func loginDidCancel_hidesSpinner() {
        let (sut, _, _, _) = makeSUT()
        sut.loginWillStart()

        sut.loginDidCancel()

        #expect(!sut.isLoggingIn)
        #expect(!sut.isBusy)
    }

    @Test func didCompleteLogin_clearsLoginSpinner() async {
        let (sut, _, _, _) = makeSUT(token: FacebookToken(tokenString: "token-123"))
        sut.loginWillStart()

        await sut.didCompleteLogin(error: nil)

        #expect(!sut.isLoggingIn)
        #expect(!sut.isBusy)
    }

    @Test func didCompleteLogin_connectsAndFlagsLogin_onSuccess() async {
        let session = FakeSession()
        session.token = FacebookToken(tokenString: "token-123")
        let sut = FacebookLoginViewModel(
            gateway: FakeGateway(), settings: FakeSettings(),
            facebookSessionService: session)

        await sut.didCompleteLogin(error: nil)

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
            gateway: FakeGateway(), settings: FakeSettings(),
            facebookSessionService: session, tracking: tracking)

        await sut.onAppear()

        #expect(tracking.requestCount == 1)
        #expect(sut.isTrackingAuthorized)
        #expect(sut.result == .connected)
    }

    @Test func handleTrackingTap_routesToTheAuthorizer() async {
        let tracking = FakeTracking(authorized: false)
        let sut = FacebookLoginViewModel(
            gateway: FakeGateway(), settings: FakeSettings(),
            facebookSessionService: FakeSession(), tracking: tracking)

        await sut.handleTrackingTap()

        #expect(tracking.promptCount == 1)
        #expect(!sut.isTrackingAuthorized)
    }

    @Test func didCompleteLogin_failsOnError() async {
        let sut = FacebookLoginViewModel(
            gateway: FakeGateway(), settings: FakeSettings(),
            facebookSessionService: FakeSession())

        await sut.didCompleteLogin(error: oauthError)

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
        #expect(sut.overviewItems.map(\.subtitle) == ["average per post", "average per post"])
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

    @Test func metricCaption_saysWhetherTheGaugeShowsANumberOrAPercentage() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.metricCaption == "Number per post")

        sut.showValues(false)
        #expect(sut.metricCaption == "Percentage per post")
    }

    @Test func infoInEveryState_listsTheSixExplanationsIncludingTheShownOne() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.infoInEveryState.count == 6)
        #expect(Set(sut.infoInEveryState.map(\.id)).count == 6)
        #expect(sut.infoInEveryState.contains(sut.info))

        sut.showValues(false)
        sut.selectMetric(.views)
        #expect(sut.infoInEveryState.contains(sut.info))
    }

    @Test func info_givesTheFormulaInSeparatePartsAndWhyTheShownNumberMatters() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.info.title == "Engagement")
        #expect(sut.info.formulaParts.map(\.text) == ["Likes", "+", "comments", "+", "saves", "+", "shares"])
        #expect(sut.info.formulaParts.map(\.kind) == [.term, .operation, .term, .operation, .term, .operation, .term])
        #expect(sut.info.message == "The more a post makes people react, the more Instagram shows it.")

        sut.showValues(false)
        #expect(sut.info.title == "Engagement rate")
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "followers", "×", "100"])

        sut.selectMetric(.reach)
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "reach", "×", "100"])
        #expect(sut.info.message == "Tells whether the post pleases those who see it, however far it spread.")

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
        #expect(sut.gaugeAverageText == "your average  18")
        #expect(sut.gaugeComparisonText == "33% below your average")

        sut.selectPost(id: 1)
        #expect(sut.gaugeComparisonText == "33% above your average")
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
