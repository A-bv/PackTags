import ConnectedInsights
import Testing
@testable import PackTags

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
            (likes: 0, comments: 0, reach: 0, impressions: 0, engagement: 0)
        ])

        for metric in [AnalyticsMetric.engagement, .reach, .views] {
            let model = try #require(ProfileDataTransformer.transform(
                response: profile, metric: metric, rawInsights: false))
            #expect(model.posts.map(\.rate) == [0])
        }
    }

    @Test func transform_aPostWithReactionsButNoViews_isLeftOutOfTheAverage() throws {
        let profile = try makeProfile(followers: 200, medias: [
            (likes: 12, comments: 0, reach: 50, impressions: 0, engagement: 12),
            (likes: 20, comments: 4, reach: 300, impressions: 400, engagement: 24)
        ])

        let views = try #require(ProfileDataTransformer.transform(response: profile, metric: .views))
        #expect(views.posts.map(\.rate) == [nil, 400])
        #expect(views.averageRate == 400)

        let viewRates = try #require(ProfileDataTransformer.transform(response: profile, metric: .views, rawInsights: false))
        #expect(viewRates.posts.map(\.rate) == [nil, 6])

        let reach = try #require(ProfileDataTransformer.transform(response: profile, metric: .reach))
        #expect(reach.posts.map(\.rate) == [50, 300])
    }
}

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
