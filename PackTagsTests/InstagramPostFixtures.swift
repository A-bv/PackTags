import Foundation
@testable import PackTags
import ConnectedInsights

func makePosts(captions: [String?]) throws -> [InstagramPost] {
    let posts = captions.map { caption -> [String: Any] in
        caption.map { ["caption": $0] } ?? [:]
    }
    let data = try JSONSerialization.data(withJSONObject: posts)
    return try JSONDecoder().decode([InstagramPost].self, from: data)
}

struct SummaryPostFixture {
    var caption: String?
    var mediaType: String?
}

func makeSummaryPosts(_ fixtures: [SummaryPostFixture]) throws -> [InstagramPost] {
    let json = fixtures.map { fixture -> [String: Any] in
        var fields: [String: Any] = [:]
        if let caption = fixture.caption { fields["caption"] = caption }
        if let mediaType = fixture.mediaType { fields["media_type"] = mediaType }
        return fields
    }
    let data = try JSONSerialization.data(withJSONObject: json)
    return try JSONDecoder().decode([InstagramPost].self, from: data)
}
