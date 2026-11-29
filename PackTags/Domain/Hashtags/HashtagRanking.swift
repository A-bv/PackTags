struct RankedHashtag: Hashable {
    let name: String
    let postCount: Int
}

enum HashtagRanking {
    static func rank(captions: [String?], limit: Int) -> [RankedHashtag] {
        let postCounts = captions.reduce(into: [String: Int]()) { counts, caption in
            for hashtag in distinctLowercasedHashtags(in: caption) {
                counts[hashtag, default: 0] += 1
            }
        }
        return postCounts
            .map { RankedHashtag(name: $0.key, postCount: $0.value) }
            .sorted(by: hasMorePostsOrComesFirstAlphabetically)
            .prefix(limit)
            .map { $0 }
    }

    private static func distinctLowercasedHashtags(in caption: String?) -> Set<String> {
        Set((caption.map(HashtagParser.parse) ?? []).map { $0.lowercased() })
    }

    private static func hasMorePostsOrComesFirstAlphabetically(
        _ lhs: RankedHashtag, _ rhs: RankedHashtag
    ) -> Bool {
        lhs.postCount == rhs.postCount ? lhs.name < rhs.name : lhs.postCount > rhs.postCount
    }
}
