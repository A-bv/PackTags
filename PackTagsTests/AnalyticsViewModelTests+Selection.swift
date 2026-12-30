import ConnectedInsights
import Testing
@testable import PackTags

extension AnalyticsViewModelTests {
    @Test func selectedRate_tracksTheSelectedBar() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.selectedPostId == 0)
        #expect(sut.selectedRate == 12)
        sut.selectPost(id: 1)
        #expect(sut.selectedRate == 24)
    }

    @Test func aPostWithReactionsButNoViews_showsThatTheFigureIsMissing() async throws {
        let sut = makeSUT(profile: try makeProfile(followers: 200, medias: [
            (likes: 12, comments: 0, reach: 50, impressions: 0, engagement: 12),
            (likes: 20, comments: 4, reach: 300, impressions: 400, engagement: 24)
        ]))
        await sut.load()
        #expect(sut.gaugeValueText == "12")

        sut.selectMetric(.views)
        #expect(sut.gaugeValueText == "-")
        #expect(sut.gaugeAverageText == "400")
        #expect(sut.gaugeChangeText == "Not provided")
        #expect(sut.gaugeDirection == nil)
        #expect(sut.spokenResult == "Views of your latest post: not provided by Instagram.")

        sut.selectPost(id: 1)
        #expect(sut.gaugeValueText == "400")
        #expect(sut.gaugeDirection == .inLine)
    }

    @Test func whenNoPostHasViews_theAverageIsMissingToo() async throws {
        let sut = makeSUT(profile: try makeProfile(medias: [
            (likes: 12, comments: 0, reach: 50, impressions: 0, engagement: 12)
        ]))
        await sut.load()

        sut.selectMetric(.views)

        #expect(sut.gaugeValueText == "-")
        #expect(sut.gaugeAverageText == "-")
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

    @Test func reactions_areHidden_whenThePostSelectorShowsThem() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(!sut.showsReactions)
    }

    @Test func reactions_areShown_forASinglePost() async throws {
        let sut = makeSUT(profile: try makeProfile(followers: 100, medias: [
            (likes: 5, comments: 1, reach: 50, impressions: 80, engagement: 6)
        ]))
        await sut.load()

        #expect(sut.showsReactions)
        #expect(sut.reactionsTitle == "Reactions")
        #expect(sut.overviewItems.map(\.label) == ["Likes", "Comments"])
        #expect(sut.overviewItems.map(\.spokenLabel) == ["Likes: 5", "Comments: 1"])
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
        #expect(sut.spokenSinglePostResult == "Engagement of your latest post: 6.")
    }

    @Test func isBesideTheSelectedPost_refusesTheSelectedPostAndTheJumps() async throws {
        let post = (likes: 1, comments: 1, reach: 1, impressions: 1, engagement: 1)
        let sut = makeSUT(profile: try makeProfile(medias: [post, post, post, post]))
        await sut.load()
        sut.selectPost(id: 1)

        #expect([0, 1, 2, 3].map(sut.isBesideTheSelectedPost) == [true, false, true, false])
    }

    @Test func bars_carryTheirRateText_andTheAverageLineHeight() async throws {
        let sut = makeSUT(profile: try twoPostProfile())

        await sut.load()

        #expect(sut.barChartData.map(\.rateText) == ["12", "24"])
        #expect(sut.averageBarHeight == BarChartPostModel.barHeight(rate: 18, maxRate: 24))
    }
}
