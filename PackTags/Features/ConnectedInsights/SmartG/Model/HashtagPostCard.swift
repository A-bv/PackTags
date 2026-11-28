import Foundation
import InstagramGraph

/// One post of the searched hashtag, ready for the carousel. A zero count has no text,
/// so its label stays hidden.
struct HashtagPostCard: Identifiable, Hashable {
    let id: Int
    let imageURL: URL
    let likes: String?
    let comments: String?
    let hashtagCount: String?

    /// Keeps the posts that have an image and both counts, in search order.
    static func cards(from posts: [InstagramPost]) -> [HashtagPostCard] {
        posts.enumerated().compactMap { position, post in
            guard let imageURL = post.mediaUrl,
                  let likeCount = post.likeCount,
                  let commentsCount = post.commentsCount
            else { return nil }
            return HashtagPostCard(
                id: position,
                imageURL: imageURL,
                likes: countText(likeCount),
                comments: countText(commentsCount),
                hashtagCount: countText(hashtagCount(in: post.caption)))
        }
    }

    private static func hashtagCount(in caption: String?) -> Int {
        caption.map(HashtagParser.parse)?.count ?? 0
    }

    private static func countText(_ count: Int) -> String? {
        count > 0 ? MetricFormatter.compact(Double(count), noDecimal: true) : nil
    }
}
