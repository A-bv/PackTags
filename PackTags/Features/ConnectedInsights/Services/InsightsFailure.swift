import Foundation
import ConnectedInsights

enum InsightsFailure: Equatable {
    case connection
    case sessionExpired
    case other

    private enum Strings {
        static let sessionExpired = "Your Facebook session has expired.\nLog in again to continue.".localized()
        static let other = "Instagram couldn't answer.\nTry again later.".localized()
        static let logInAgain = "Log in again".localized()
        static let retry = "Retry".localized()
    }

    private static let unknownHashtagCode = 24

    init(_ error: Error) {
        if Self.isConnectionFailure(error) {
            self = .connection
        } else if Self.isExpiredSession(error) {
            self = .sessionExpired
        } else {
            self = .other
        }
    }

    func message(whenOffline offlineMessage: String) -> String {
        switch self {
        case .connection: return offlineMessage
        case .sessionExpired: return Strings.sessionExpired
        case .other: return Strings.other
        }
    }

    var recoveryTitle: String {
        self == .sessionExpired ? Strings.logInAgain : Strings.retry
    }

    static func isUnknownHashtag(_ error: Error) -> Bool {
        (error as? InstagramGraphServiceError)?.metaError?.code == unknownHashtagCode
    }

    static func happenedBeforeTheSearch(_ error: Error) -> Bool {
        if case let InstagramGraphServiceError.networkError(cause) = error { return isOffline(cause) }
        if case InstagramGraphServiceError.missingCredentials = error { return true }
        return isExpiredSession(error)
    }

    private static func isOffline(_ error: Error) -> Bool {
        let offlineCodes: [URLError.Code] = [
            .notConnectedToInternet, .dataNotAllowed, .cannotFindHost, .dnsLookupFailed, .cannotConnectToHost
        ]
        return (error as? URLError).map { offlineCodes.contains($0.code) } ?? false
    }

    private static func isConnectionFailure(_ error: Error) -> Bool {
        if error is TimedOutError { return true }
        if case InstagramGraphServiceError.networkError = error { return true }
        return false
    }

    private static func isExpiredSession(_ error: Error) -> Bool {
        if error is ConnectedInsightsError { return true }
        guard let error = error as? InstagramGraphServiceError else { return false }
        if case let .missingCredentials(hasToken, _) = error { return !hasToken }
        return error.isExpiredToken
    }
}
