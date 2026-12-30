import ConnectedInsights
import Testing
@testable import PackTags

extension AnalyticsViewModelTests {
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

        #expect(AnalyticsMetric.allCases.map(sut.metricSymbolName) == ["suit.heart.fill", "person.2", "eye"])
    }

    @Test func spokenRatesToggle_namesTheRateOfTheMetric_onOrOff() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()
        #expect(sut.spokenRatesToggle == "Engagement rate")

        sut.selectMetric(.reach)
        sut.showValues(false)
        #expect(sut.spokenRatesToggle == "Engagement rate by reach")
    }

    @Test func info_givesTheFormulaInSeparatePartsAndWhyTheShownNumberMatters() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.info.title == "Engagement")
        #expect(sut.info.formulaParts.map(\.text) == ["likes", "+", "comments", "+", "saves", "+", "shares"])
        #expect(sut.info.formulaParts.map(\.kind) == [
            .icon(systemImageName: "heart"), .operation,
            .icon(systemImageName: "bubble"), .operation,
            .icon(systemImageName: "bookmark"), .operation,
            .icon(systemImageName: "paperplane")])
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
    }

    @Test func sectionTitles_nameEachStepOfTheScreen() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.metricSelectionTitle == "Metric selection")
        #expect(sut.postSelectionTitle == "Post selection")
        #expect(sut.infoTitle == "Information: Engagement")
        #expect(sut.resultTitle == "Post result")
    }

    @Test func spokenInfo_explainsTheCurrentMode() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenInfo == "Engagement equals likes + comments + saves + shares. Purpose: Spot the posts that get the most reactions.")

        sut.showValues(false)
        #expect(sut.infoTitle == "Information: Engagement rate")
        #expect(sut.spokenInfo == "Engagement rate equals Engagement ÷ followers × 100. Purpose: The engagement rate tells if your followers react.")
    }

    @Test func spokenMetricSelectionTitle_namesTheCurrentMetric() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()
        #expect(sut.spokenMetricSelectionTitle == "Metric selection. Currently selected metric: Engagement")

        sut.selectMetric(.reach)
        sut.showValues(false)
        #expect(sut.spokenMetricSelectionTitle == "Metric selection. Currently selected metric: Engagement rate by reach")
    }

    @Test func spokenResult_isAParagraphOnTheSelectedPostAndTheAverage() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenResult
            == "Engagement of your latest post: 12. That is 33% below your average, which is 18 over your last 2 posts.")

        sut.selectPost(id: 1)
        #expect(sut.spokenResult
            == "Engagement of post 1 of 2: 24. That is 33% above your average, which is 18 over your last 2 posts.")

        sut.showValues(false)
        #expect(sut.spokenResult.hasPrefix("Engagement rate of post 1 of 2: 2.4 %."))
    }

    @Test func spokenResult_givesLargeNumbersInFull() async throws {
        let sut = makeSUT(profile: try makeProfile(followers: 100, medias: [
            (likes: 5, comments: 1, reach: 7300, impressions: 8000, engagement: 6)
        ]))
        await sut.load()
        sut.selectMetric(.reach)

        #expect(sut.gaugeValueText == "7.3K")
        #expect(sut.spokenSinglePostResult == "Reach of your latest post: 7,300.")
    }

    @Test func spokenSelectedPost_givesItsPositionThenItsReactions() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.spokenSelectedPost == "Selected post: 2 of 2, the latest. Likes: 10. Comments: 2.")
    }

    @Test func spokenSelection_givesThePlaceOfEachPost_fromTheOldestToTheLatest() async throws {
        let post = (likes: 1, comments: 1, reach: 1, impressions: 1, engagement: 1)
        let sut = makeSUT(profile: try makeProfile(medias: [post, post, post]))
        await sut.load()

        #expect([2, 1, 0].map(sut.spokenSelection(ofPost:)) == [
            "Selected post: 1 of 3, the oldest",
            "Selected post: 2 of 3",
            "Selected post: 3 of 3, the latest"
        ])
    }

    @Test func emptyStateMessage_isNil_whenPostsHaveRates() async throws {
        let sut = makeSUT(profile: try twoPostProfile())
        await sut.load()

        #expect(sut.emptyStateMessage == nil)
    }
}
