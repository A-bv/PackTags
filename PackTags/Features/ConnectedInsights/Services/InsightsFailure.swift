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

    private enum GraphErrorCode {
        static let unknownHashtag = 24
        static let invalidToken = 190
    }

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
        graphErrorCode(of: error) == GraphErrorCode.unknownHashtag
    }

    private static func isConnectionFailure(_ error: Error) -> Bool {
        if error is TimedOutError { return true }
        if case InstagramGraphServiceError.networkError = error { return true }
        return false
    }

    private static func isExpiredSession(_ error: Error) -> Bool {
        if case ConnectedInsightsError.missingFacebookToken = error { return true }
        if case let InstagramGraphServiceError.missingCredentials(hasToken, _) = error { return !hasToken }
        return graphErrorCode(of: error) == GraphErrorCode.invalidToken
    }

    private static func graphErrorCode(of error: Error) -> Int? {
        guard case let InstagramGraphServiceError.graphHTTPError(_, body) = error else { return nil }
        return try? JSONDecoder().decode(GraphErrorResponse.self, from: Data(body.utf8)).error.code
    }
}

private struct GraphErrorResponse: Decodable {
    struct Details: Decodable {
        let code: Int
    }

    let error: Details
}
