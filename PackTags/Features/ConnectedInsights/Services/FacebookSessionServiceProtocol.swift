protocol FacebookSessionServiceProtocol {
    func currentToken() -> FacebookToken
    @MainActor func logIn(permissions: [String]) async -> FacebookLoginOutcome
    func resetSession()
}
