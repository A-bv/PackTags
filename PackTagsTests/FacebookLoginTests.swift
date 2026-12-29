import Testing
import class FBSDKCoreKit.Settings
import Foundation
@testable import PackTags
import ConnectedInsights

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
        func reset() -> Bool {
            resetCount += 1
            return true
        }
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

    @Test func validateSetup_sessionExpired_onAnyLoginErrorFromMeta() async {
        let missingPermission = InstagramGraphServiceError.graphHTTPError(
            statusCode: 403, body: #"{"error":{"type":"OAuthException","code":10}}"#)
        let (sut, _, session, _) = makeSUT(token: FacebookToken(tokenString: "token-123"), setupError: missingPermission)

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

extension FacebookLoginNavigation {
    static var ignored: FacebookLoginNavigation {
        FacebookLoginNavigation(close: {}, didConnect: {}, didFindExistingConnection: {}, showSetupInfo: {})
    }
}

// MARK: - Facebook SDK version

@Suite struct FacebookSDKVersionTests {

    @MainActor
    @Test func theFacebookSDKUsesTheSameAPIVersionAsTheInsights() {
        #expect(Settings.shared.graphAPIVersion == ConnectedInsightsConfiguration.production.graphAPIVersion)
    }
}
