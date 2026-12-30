import ConnectedInsights
import Testing
@testable import PackTags

@MainActor
@Suite struct AnalyticsViewModelTests {
    private final class DelayedGateway: ConnectedInsightsGatewayProtocol {
        let profile: Profile
        let delay: Duration
        init(profile: Profile, delay: Duration) { self.profile = profile; self.delay = delay }
        func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
        func setup(facebookToken: String) async throws {}
        func reset() -> Bool { true }
        func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
        func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
        func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
            try await Task.sleep(for: delay)
            return profile
        }
    }

    func makeSUT(profile: Profile) -> AnalyticsViewModel {
        AnalyticsViewModel(gateway: StubGateway(profile: profile))
    }

    @Test func load_timesOut_andFlagsError_whenTheRequestHangs() async throws {
        let sut = AnalyticsViewModel(
            gateway: DelayedGateway(profile: try twoPostProfile(), delay: .seconds(60)),
            loadTimeout: 0.05)

        await sut.load()

        #expect(sut.failure == .connection)
        #expect(sut.profile == nil)
    }

    @Test func load_whenCancelled_doesNotMutateState() async throws {
        let sut = AnalyticsViewModel(
            gateway: DelayedGateway(profile: try twoPostProfile(), delay: .seconds(60)))

        let task = Task { await sut.load() }
        task.cancel()
        await task.value

        #expect(sut.profile == nil)
        #expect(sut.failure == nil)
    }

    private final class FailingOnceGateway: ConnectedInsightsGatewayProtocol {
        private let profile: Profile
        private var error: Error?
        init(error: Error, then profile: Profile) { self.error = error; self.profile = profile }
        func accessState() -> ConnectedInsightsAccessState { .ready }
        func setup(facebookToken: String) async throws {}
        func reset() -> Bool { true }
        func businessDiscovery(account: String) async throws -> Profile { profile }
        func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
        func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
            defer { error = nil }
            if let error { throw error }
            return profile
        }
    }

    @Test func load_whenTheSessionExpired_asksToLogInThenLoadsTheProfile() async throws {
        let expiredToken = InstagramGraphServiceError.graphHTTPError(
            statusCode: 400, body: #"{"error":{"type":"OAuthException","code":190}}"#)
        var timesAskedToLogIn = 0
        let profile = try twoPostProfile()
        let sut = AnalyticsViewModel(
            gateway: FailingOnceGateway(error: expiredToken, then: profile),
            askToLogIn: { onLoggedIn in
                timesAskedToLogIn += 1
                onLoggedIn()
            })

        await sut.load()
        #expect(sut.failure == .sessionExpired)
        #expect(sut.failureMessage == "Your Facebook session has expired.\nLog in again to continue.")

        await sut.recoverFromFailure()
        #expect(timesAskedToLogIn == 1)
        await waitUntil { sut.profile != nil }
        #expect(sut.failure == nil)
    }

    @Test(arguments: [
        ConnectedInsightsError.setupRequired, .missingFacebookToken, .missingInstagramBusinessAccountId
    ])
    func load_whenTheAccountIsNoLongerSetUp_offersToLogInAgain(error: ConnectedInsightsError) async throws {
        let sut = AnalyticsViewModel(gateway: FailingOnceGateway(error: error, then: try twoPostProfile()))

        await sut.load()

        #expect(sut.failure == .sessionExpired)
        #expect(sut.failure?.recoveryTitle == "Log in again")
    }

    @Test func load_whenTheServerFails_retriesWithoutAskingToLogIn() async throws {
        let profile = try twoPostProfile()
        let sut = AnalyticsViewModel(
            gateway: FailingOnceGateway(error: InstagramGraphServiceError.emptyResponse, then: profile),
            askToLogIn: { _ in Issue.record("No login is needed") })

        await sut.load()
        #expect(sut.failure == .other)
        #expect(sut.failureMessage == "Instagram couldn't answer.\nTry again later.")

        await sut.recoverFromFailure()
        #expect(sut.failure == nil)
        #expect(sut.profile != nil)
    }

    func twoPostProfile() throws -> Profile {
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
}
