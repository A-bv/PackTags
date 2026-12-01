import Foundation
import ConnectedInsights

struct HashtagPostCard: Identifiable, Hashable {
    let id: Int
    let imageURL: URL
    let likes: String?
    let comments: String?
    let hashtagCount: String?

    static func cards(from posts: [InstagramPost]) -> [HashtagPostCard] {
        posts.enumerated().compactMap { position, post in
            guard let imageURL = post.mediaUrl,
                  let likeCount = post.likeCount,
                  let commentsCount = post.commentsCount
            else { return nil }
            return HashtagPostCard(
                id: position,
                imageURL: imageURL,
                likes: countTextHidingZero(likeCount),
                comments: countTextHidingZero(commentsCount),
                hashtagCount: countTextHidingZero(hashtagCount(in: post.caption)))
        }
    }

    private static func hashtagCount(in caption: String?) -> Int {
        caption.map(HashtagParser.parse)?.count ?? 0
    }

    private static func countTextHidingZero(_ count: Int) -> String? {
        count > 0 ? MetricFormatter.compact(Double(count), noDecimal: true) : nil
    }
}
