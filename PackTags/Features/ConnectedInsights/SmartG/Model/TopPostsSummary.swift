import Foundation
import ConnectedInsights

struct TopPostsSummary: Equatable {
    enum Format: Hashable {
        case videos
        case carousels
        case photos

        static let tieBreakOrder: [Format] = [.videos, .carousels, .photos]
    }

    let hashtagsPerPost: Int?
    let typicalLikes: Int?
    let mostCommonFormat: Format?

    init(posts: [InstagramPost]) {
        hashtagsPerPost = Self.averageHashtagCount(in: posts)
        typicalLikes = Self.medianLikes(in: posts)
        mostCommonFormat = Self.mostCommonFormat(in: posts)
    }

    private static func averageHashtagCount(in posts: [InstagramPost]) -> Int? {
        guard !posts.isEmpty else { return nil }
        let hashtagCount = posts.reduce(0) { total, post in
            total + (post.caption.map(HashtagParser.parse)?.count ?? 0)
        }
        return Int((Double(hashtagCount) / Double(posts.count)).rounded())
    }

    private static func medianLikes(in posts: [InstagramPost]) -> Int? {
        let likes = posts.compactMap(\.likeCount).sorted()
        guard !likes.isEmpty else { return nil }
        let middle = likes.count / 2
        return likes.count.isMultiple(of: 2) ? (likes[middle - 1] + likes[middle]) / 2 : likes[middle]
    }

    private static func mostCommonFormat(in posts: [InstagramPost]) -> Format? {
        let counts = posts.compactMap { format(of: $0.mediaType) }
            .reduce(into: [Format: Int]()) { counts, format in counts[format, default: 0] += 1 }
        guard let highestCount = counts.values.max() else { return nil }
        return Format.tieBreakOrder.first { counts[$0] == highestCount }
    }

    private static func format(of mediaType: InstagramMediaType?) -> Format? {
        switch mediaType {
        case .video: return .videos
        case .carouselAlbum: return .carousels
        case .image: return .photos
        case .unknown, .none: return nil
        }
    }
}
