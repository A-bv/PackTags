import Foundation
import ConnectedInsights

@Observable
@MainActor
final class FacebookLoginViewModel {
    enum SetupResult: Equatable {
        case connected
        case sessionExpired
        case failed(message: String?)
    }

    let loginPermissions = [
        "instagram_basic",
        "pages_show_list",
        "instagram_manage_insights",
        "business_management"
    ]

    private(set) var isValidating = false
    private(set) var isLoggingIn = false
    private(set) var result: SetupResult?
    private(set) var connectedViaLogin = false
    private(set) var isTrackingAuthorized: Bool

    private let gateway: any ConnectedInsightsGatewayProtocol
    private let settings: any AppSettingsProtocol
    private let facebookSessionService: any FacebookSessionServiceProtocol
    private let tracking: any AppTrackingAuthorizerProtocol
    private let navigation: FacebookLoginNavigation

    var hasSeenSetupInfo: Bool { settings.setupInfoShown }
    var isBusy: Bool { isLoggingIn || isValidating }

    init(
        gateway: any ConnectedInsightsGatewayProtocol,
        settings: any AppSettingsProtocol,
        navigation: FacebookLoginNavigation,
        facebookSessionService: any FacebookSessionServiceProtocol = FacebookSessionService(),
        tracking: any AppTrackingAuthorizerProtocol = AppTrackingAuthorizer()
    ) {
        self.gateway = gateway
        self.settings = settings
        self.facebookSessionService = facebookSessionService
        self.tracking = tracking
        self.navigation = navigation
        self.isTrackingAuthorized = tracking.isAuthorized
    }

    func close() {
        navigation.close()
    }

    func showSetupInfo() {
        navigation.showSetupInfo()
    }

    func confirmConnected() {
        clearResult()
        navigation.didConnect()
    }

    func acknowledgeExistingConnection() {
        clearResult()
        navigation.didFindExistingConnection()
    }

    func onAppear() async {
        _ = await tracking.requestIfNeeded()
        isTrackingAuthorized = tracking.isAuthorized
        guard facebookSessionService.currentToken().tokenString != nil else { return }
        await validateSetup(markLoginAttempt: false)
    }

    func loginWillStart() {
        isLoggingIn = true
    }

    func loginDidCancel() {
        isLoggingIn = false
    }

    func didCompleteLogin(error: Error?) async {
        isLoggingIn = false
        if let error {
            AppLogger.login.error("Facebook login failed: \(error.localizedDescription, privacy: .private)")
            result = .failed(message: error.localizedDescription)
            return
        }
        await validateSetup(markLoginAttempt: true)
    }

    func handleTrackingTap() async {
        await tracking.promptOrOpenSettings()
        isTrackingAuthorized = tracking.isAuthorized
    }

    func validateSetup(markLoginAttempt: Bool = false) async {
        if markLoginAttempt { settings.pressedFacebookLoginButton = true }
        isValidating = true
        defer { isValidating = false }

        let token = facebookSessionService.currentToken()
        AppLogger.login.info("Setup token check: \(token.diagnostic, privacy: .private)")
        guard let tokenString = token.tokenString else {
            resetFacebookSession()
            result = .sessionExpired
            return
        }
        do {
            try await gateway.setup(facebookToken: tokenString)
            connectedViaLogin = markLoginAttempt
            result = .connected
        } catch {
            AppLogger.login.info("Setup failed: \(error.localizedDescription, privacy: .private)")
            if Self.isRecoverableAuthFailure(error) {
                resetFacebookSession()
                result = .sessionExpired
            } else {
                result = .failed(message: error.localizedDescription)
            }
        }
    }

    func resetFacebookSession() {
        facebookSessionService.resetSession()
        gateway.reset()
        settings.pressedFacebookLoginButton = false
        AppLogger.login.info("Facebook SDK session and connected insights setup were reset.")
    }

    func clearResult() {
        result = nil
    }

    static func isRecoverableAuthFailure(_ error: Error) -> Bool {
        if case ConnectedInsightsError.missingFacebookToken = error { return true }
        guard let graphError = error as? InstagramGraphServiceError else { return false }
        switch graphError {
        case let .graphHTTPError(_, body):
            return body.contains("OAuthException") || body.contains("\"code\":190")
        case let .missingCredentials(hasToken, _):
            return !hasToken
        default:
            return false
        }
    }
}
