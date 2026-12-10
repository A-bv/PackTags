import Foundation
import FBSDKLoginKit

final class FacebookSessionService: FacebookSessionServiceProtocol {
    private struct InvalidLoginConfiguration: Error {}

    private let loginManager = LoginManager()

    func currentToken() -> FacebookToken {
        guard let token = AccessToken.current else {
            return FacebookToken(tokenString: nil, diagnostic: "AccessToken.current=nil")
        }
        return FacebookToken(
            tokenString: token.tokenString,
            diagnostic: "AccessToken.current=present, isExpired=\(token.isExpired), expirationDate=\(token.expirationDate)")
    }

    @MainActor
    func logIn(permissions: [String]) async -> FacebookLoginOutcome {
        guard let configuration = LoginConfiguration(permissions: permissions, tracking: .enabled) else {
            return .failed(InvalidLoginConfiguration())
        }
        return await withCheckedContinuation { continuation in
            loginManager.logIn(configuration: configuration) { result in
                continuation.resume(returning: Self.outcome(of: result))
            }
        }
    }

    func resetSession() {
        loginManager.logOut()
    }

    private static func outcome(of result: LoginResult) -> FacebookLoginOutcome {
        switch result {
        case .success: return .loggedIn
        case .cancelled: return .cancelled
        case .failed(let error): return .failed(error)
        }
    }
}
