/// A hashtag and how many of the searched posts use it.
struct RankedHashtag: Hashable {
    let name: String
    let postCount: Int
}

enum HashtagRanking {
    /// Ranks hashtags by how many captions use them, most used first. A hashtag counts
    /// once per post and case-insensitively, as Instagram treats it. Ties are ordered
    /// by name, so the same search always gives the same list.
    static func rank(captions: [String?], limit: Int) -> [RankedHashtag] {
        let postCounts = captions.reduce(into: [String: Int]()) { counts, caption in
            for hashtag in distinctHashtags(in: caption) {
                counts[hashtag, default: 0] += 1
            }
        }
        return postCounts
            .map { RankedHashtag(name: $0.key, postCount: $0.value) }
            .sorted(by: isRankedBefore)
            .prefix(limit)
            .map { $0 }
    }

    private static func distinctHashtags(in caption: String?) -> Set<String> {
        Set((caption.map(HashtagParser.parse) ?? []).map { $0.lowercased() })
    }

    private static func isRankedBefore(_ lhs: RankedHashtag, _ rhs: RankedHashtag) -> Bool {
        lhs.postCount == rhs.postCount ? lhs.name < rhs.name : lhs.postCount > rhs.postCount
    }
}
