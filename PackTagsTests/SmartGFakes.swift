import ConnectedInsights
import Foundation
import os
@testable import PackTags

// swiftlint:disable:next large_tuple
func makeCardPosts(_ posts: [(caption: String?, imageURL: String?, likes: Int?, comments: Int?)])
    throws -> [InstagramPost] {
    let json = posts.map { post -> [String: Any] in
        var fields: [String: Any] = [:]
        if let caption = post.caption { fields["caption"] = caption }
        if let imageURL = post.imageURL { fields["media_url"] = imageURL }
        if let likes = post.likes { fields["like_count"] = likes }
        if let comments = post.comments { fields["comments_count"] = comments }
        return fields
    }
    let data = try JSONSerialization.data(withJSONObject: json)
    return try JSONDecoder().decode([InstagramPost].self, from: data)
}

extension SmartGViewModel {
    func search(_ hashtag: String) async {
        hashtagEntry = hashtag
        await submitSearch()
    }
}

func makeThemeRepository() -> CoreDataThemeRepository {
    CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
}

struct StubHashtagGateway: ConnectedInsightsGatewayProtocol, @unchecked Sendable {
    let posts: [InstagramPost]
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { posts }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }
}

final class SpyHashtagRepository: HashtagRepositoryProtocol {
    private(set) var recorded: [String] = []
    var saved: [SavedHashtag] = []
    func recordSearch(_ hashtag: String) {
        recorded.append(hashtag)
        saved.append(SavedHashtag(title: hashtag, searchDate: Date()))
    }
    func savedHashtags() -> [SavedHashtag] { saved }
}

final class DelayedRecordingGateway: ConnectedInsightsGatewayProtocol, @unchecked Sendable {
    private let requestedLog = OSAllocatedUnfairLock(initialState: [String]())
    private let slowHashtag: String
    private let slowDelay: Duration

    var requested: [String] { requestedLog.withLock { $0 } }

    init(slowHashtag: String, slowDelay: Duration = .milliseconds(100)) {
        self.slowHashtag = slowHashtag
        self.slowDelay = slowDelay
    }

    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }

    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] {
        requestedLog.withLock { $0.append(searchedHashtag) }
        if searchedHashtag == slowHashtag { try? await Task.sleep(for: slowDelay) }
        return (try? makePosts(captions: ["#\(searchedHashtag)"])) ?? []
    }
}

struct EmptyHashtagGateway: ConnectedInsightsGatewayProtocol {
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { [] }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }
}

struct ThrowingGateway: ConnectedInsightsGatewayProtocol {
    let error: Error
    func accessState() -> ConnectedInsightsAccessState { .needsSetup(.setupRequired) }
    func setup(facebookToken: String) async throws {}
    func reset() -> Bool { true }
    func businessDiscovery(account: String) async throws -> Profile { throw ConnectedInsightsError.setupRequired }
    func searchHashtag(searchedHashtag: String, mediaLimit: Int) async throws -> [InstagramPost] { throw error }
    func loadProfileForAnalytics(mediaLimit: Int?) async throws -> Profile {
        throw ConnectedInsightsError.setupRequired
    }
}
