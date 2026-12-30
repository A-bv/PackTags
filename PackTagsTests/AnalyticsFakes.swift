import ConnectedInsights
import Foundation
@testable import PackTags

func makeProfile(
    followers: Int? = nil,
    // swiftlint:disable:next large_tuple
    medias: [(likes: Int, comments: Int, reach: Int, impressions: Int, engagement: Int)]? = nil,
    indexWithoutInsights: Int? = nil
) throws -> Profile {
    var profile: [String: Any] = ["id": "1", "username": "packtags"]
    if let followers { profile["followers_count"] = followers }
    if let medias {
        profile["media"] = ["data": medias.enumerated().map { index, media in
            [
                "like_count": media.likes,
                "comments_count": media.comments,
                "caption": "#sun",
                "insights": ["data": index == indexWithoutInsights ? [] : [
                    ["name": "reach", "values": [["value": media.reach]]],
                    ["name": "views", "values": [["value": media.impressions]]],
                    ["name": "total_interactions", "values": [["value": media.engagement]]]
                ]]
            ]
        }]
    }
    let data = try JSONSerialization.data(withJSONObject: profile)
    return try JSONDecoder().decode(Profile.self, from: data)
}

final class StubGateway: ConnectedInsightsGatewayProtocol {
    let profile: Profile
    init(profile: Profile) { self.profile = profile }
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile { profile }
}
