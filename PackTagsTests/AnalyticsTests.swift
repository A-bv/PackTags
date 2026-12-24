import Testing
import Foundation
@testable import PackTags
import ConnectedInsights

private func makeProfile(
    followers: Int? = nil,
    // swiftlint:disable:next large_tuple
    medias: [(likes: Int, comments: Int, reach: Int, impressions: Int, engagement: Int)]? = nil,
    indexWithoutInsights: Int? = nil
) throws -> Profile {
    var profile: [String: Any] = ["id": "1", "username": "packtags"]
    if let followers { profile["followers_count"] = followers }
    if let medias {
        profile["media"] = ["data": medias.enumerated().map { index, media in
            [
                "like_count": media.likes,
                "comments_count": media.comments,
                "caption": "#sun",
                "insights": ["data": index == indexWithoutInsights ? [] : [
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
        #expect(model.posts.map(\.likes) == [10, 20])
        #expect(model.posts.map(\.comments) == [2, 4])
    }

    @Test func transform_whenAPostHasNoInsights_keepsEachFigureOnItsOwnPost() throws {
        let profile = try makeProfile(medias: [
            (likes: 10, comments: 1, reach: 100, impressions: 200, engagement: 11),
            (likes: 20, comments: 2, reach: 100, impressions: 200, engagement: 22),
            (likes: 30, comments: 3, reach: 100, impressions: 200, engagement: 33)
        ], indexWithoutInsights: 1)

        let model = try #require(ProfileDataTransformer.transform(response: profile))

        #expect(model.posts.map(\.likes) == [10, 30])
        #expect(model.posts.map(\.comments) == [1, 3])
        #expect(model.posts.map(\.rate) == [11, 33])
        #expect(model.averageLikes == 20)
        #expect(model.averageComments == 2)
    }

    @Test func transform_rawInsights_exposesEngagementValuesUntouched() throws {
        let profile = try makeProfile(medias: [
            (likes: 1, comments: 1, reach: 100, impressions: 200, engagement: 12),
            (likes: 1, comments: 1, reach: 300, impressions: 400, engagement: 24)
        ])

        let model = try #require(ProfileDataTransformer.transform(
            response: profile, metric: .engagement, rawInsights: true))

        #expect(model.posts.map(\.rate) == [12, 24])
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

        #expect(model.posts.map(\.rate) == [5, 15])
    }

    @Test func transform_zeroDenominators_produceZeroRatesInsteadOfNaN() throws {
        let profile = try makeProfile(followers: 0, medias: [
            (likes: 1, comments: 1, reach: 0, impressions: 0, engagement: 10)
        ])

        let model = try #require(ProfileDataTransformer.transform(
            response: profile, metric: .reach, rawInsights: false))

        #expect(model.posts.map(\.rate) == [0])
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

    @Test func selectedPostFigures_giveTheLikesAndCommentsOfTheSelectedPost() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.selectedPostFigures == [
            PostFigure(value: 10.formatted(), word: "likes"),
            PostFigure(value: 2.formatted(), word: "comments"),
        ])

        sut.selectPost(id: 1)
        #expect(sut.selectedPostFigures.map(\.value) == [20.formatted(), 4.formatted()])
    }

    @Test func slidingAcrossTheBars_selectsThePostUnderTheFinger_oldestOnTheLeft() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.selectPost(atHorizontalFraction: 0.1) == .changed)
        #expect(sut.selectedPostId == 1)
        #expect(sut.selectPost(atHorizontalFraction: 0.4) == .alreadySelected)
        #expect(sut.selectPost(atHorizontalFraction: 0.9) == .changed)
        #expect(sut.selectedPostId == 0)
    }

    @Test func selectingAPost_reportsWhetherTheSelectionChanged() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.selectPost(id: 1) == .changed)
        #expect(sut.selectPost(id: 1) == .alreadySelected)
    }

    @Test func slidingPastTheEdges_keepsTheFirstOrLastBar() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        sut.selectPost(atHorizontalFraction: -0.5)
        #expect(sut.selectedPostId == 1)
        sut.selectPost(atHorizontalFraction: 1.5)
        #expect(sut.selectedPostId == 0)
    }

    @Test func overviewItems_areLabelledPerPost_forMultiplePosts() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.overviewItems.count == 2)
        #expect(sut.overviewItems.map(\.label) == ["Likes", "Comments"])
        #expect(sut.averagesTitle == "Average per post")
        #expect(sut.overviewItems[0].value == sut.overviewSectionData[0].value)
    }

    @Test func overviewItems_useRawTitles_forASinglePost() async throws {
        let sut = makeSUT(profile: try makeProfile(followers: 100, medias: [
            (likes: 5, comments: 1, reach: 50, impressions: 80, engagement: 6)
        ]))
        await sut.load()

        #expect(sut.averagesTitle == "Reactions")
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
        #expect(sut.info.message == "Spot the posts that get the most reactions.")

        sut.showValues(false)
        #expect(sut.info.title == "Engagement rate")
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "followers", "×", "100"])

        sut.selectMetric(.reach)
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "reach", "×", "100"])
        #expect(sut.info.message == "The engagement rate by reach tells if the post is liked.")

        sut.selectMetric(.views)
        #expect(sut.info.formulaParts.map(\.text) == ["Engagement", "÷", "views", "×", "100"])

        sut.showValues(true)
        #expect(sut.info.title == "Views")
        #expect(sut.info.formulaParts.map(\.text) == ["Times the post was shown"])
    }

    @Test func gaugeTitle_givesThePositionOfTheSelectedPostAmongTheBars() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.gaugeTitle == "Latest post")

        sut.selectPost(id: 1)
        #expect(sut.gaugeTitle == "Post 1 of 2")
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
        #expect(sut.spokenSinglePostValue == "Value for Engagement: 6")
    }

    @Test func gaugeTexts_describeTheSelectedPostAgainstTheAverage() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.gaugeFillFraction == 0.5)
        #expect(sut.gaugeAverageFraction == 0.75)
        #expect(sut.gaugeValueText == "12")
        #expect(sut.gaugeComparisonText == "33% below your average")
        #expect(sut.gaugeAverageText == "18")
        #expect(sut.gaugeChangeText == "33%")

        sut.selectPost(id: 1)
        #expect(sut.gaugeComparisonText == "33% above your average")
    }

    @Test func spokenHeader_namesTheAccountWithoutItsSign() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenProfile == "packtags, \(1000.formatted()) followers")
        #expect(sut.spokenSelectThePost == "Selectable bar. Double-tap to see this post.")
    }

    @Test func sectionTitles_nameEachStepOfTheScreen() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.metricSelectionTitle == "Metric selection")
        #expect(sut.postSelectionTitle == "Post selection")
        #expect(sut.resultTitle == "Post result")
    }

    @Test func spokenInfo_explainsTheCurrentMode() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenInfo == "Engagement equals likes + comments + saves + shares. Purpose: Spot the posts that get the most reactions.")

        sut.showValues(false)
        #expect(sut.spokenInfo == "Engagement rate equals Engagement ÷ followers × 100. Purpose: The engagement rate tells if your followers react.")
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
