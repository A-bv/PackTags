import ConnectedInsights

struct UnavailableConnectedInsightsGateway: ConnectedInsightsGatewayProtocol {
    // swiftlint:disable:next unneeded_synthesized_initializer
    nonisolated init() {}
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws { throw ConnectedInsightsError.setupRequired }
    func reset() -> Bool { true }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] {
        throw ConnectedInsightsError.setupRequired
    }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
}
