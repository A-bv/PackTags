#if DEBUG
import Foundation
import ConnectedInsights

struct DemoConnectedInsightsGateway: ConnectedInsightsGatewayProtocol {
    func accessState() -> ConnectedInsightsAccessState { .ready }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }

    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] {
        try Self.decode([InstagramPost].self, from: Self.samplePosts)
    }

    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        try Self.decode(Profile.self, from: Self.sampleProfile)
    }

    func businessDiscovery(account: String) async throws -> Profile {
        try Self.decode(Profile.self, from: Self.sampleProfile)
    }

    // MARK: - Sample data (Graph-API-shaped JSON)

    private static func decode<T: Decodable>(_ type: T.Type, from json: Any) throws -> T {
        try JSONDecoder().decode(T.self, from: JSONSerialization.data(withJSONObject: json))
    }

    private static func media(
        likes: Int, comments: Int, reach: Int, views: Int, interactions: Int, caption: String
    ) -> [String: Any] {
        [
            "like_count": likes,
            "comments_count": comments,
            "caption": caption,
            "insights": ["data": [
                ["name": "reach", "values": [["value": reach]]],
                ["name": "views", "values": [["value": views]]],
                ["name": "total_interactions", "values": [["value": interactions]]]
            ]]
        ]
    }

    private static var sampleProfile: [String: Any] {
        [
            "id": "1",
            "username": "packtags",
            "followers_count": 4200,
            "media": ["data": [
                media(likes: 420, comments: 31, reach: 5200, views: 7100, interactions: 468, caption: "#sunset"),
                media(likes: 510, comments: 44, reach: 6100, views: 8900, interactions: 572, caption: "#coffee"),
                media(likes: 380, comments: 22, reach: 4800, views: 4300, interactions: 410, caption: "#travel"),
                media(likes: 620, comments: 58, reach: 7300, views: 11200, interactions: 702, caption: "#food"),
                media(likes: 290, comments: 15, reach: 3900, views: 5100, interactions: 312, caption: "#design"),
                media(likes: 475, comments: 37, reach: 5600, views: 6800, interactions: 523, caption: "#city"),
                media(likes: 490, comments: 40, reach: 5900, views: 8200, interactions: 540, caption: "#beach"),
                media(likes: 360, comments: 24, reach: 4600, views: 5900, interactions: 395, caption: "#nature"),
                media(likes: 555, comments: 51, reach: 6700, views: 9800, interactions: 612, caption: "#hiking"),
                media(likes: 320, comments: 18, reach: 4300, views: 5200, interactions: 350, caption: "#books"),
                media(likes: 440, comments: 33, reach: 5300, views: 6600, interactions: 498, caption: "#music"),
                media(likes: 530, comments: 41, reach: 6100, views: 7700, interactions: 592, caption: "#island")
            ]]
        ]
    }

    private static var samplePosts: [Any] {
        let captions = [
            "#travel #wanderlust #explore #adventure #nature",
            "#travel #wanderlust #trip #mountains #sunset",
            "#travel #vacation #explore #beach #summer",
            "#travel #wanderlust #roadtrip #nature #views",
            "#travel #explore #city #architecture #streetphotography",
            "#travel #wanderlust #hiking #mountains #adventure",
            "#travel #vacation #island #beach #paradise",
            "#travel #explore #foodie #local #culture",
            "#travel #wanderlust #nature #landscape #sunset",
            "#travel #trip #adventure #explore #wanderlust"
        ]
        let likes = [1_840, 920, 2_300, 1_310, 760, 1_550, 2_010, 1_120, 980, 1_430]
        let formats = ["VIDEO", "VIDEO", "CAROUSEL_ALBUM", "VIDEO", "IMAGE", "CAROUSEL_ALBUM", "VIDEO", "IMAGE", "CAROUSEL_ALBUM", "VIDEO"]
        return captions.indices.map { index -> [String: Any] in
            ["caption": captions[index], "like_count": likes[index], "media_type": formats[index]]
        }
    }
}
#endif
