import SwiftUI
import InstagramGraph

@MainActor
@Observable
final class SmartGViewModel {
    enum SearchSubmission {
        case started
        case ignored
    }

    @ObservationIgnored private let gateway: any ConnectedInsightsGatewayProtocol
    @ObservationIgnored private let hashtagRepository: any HashtagRepositoryProtocol
    @ObservationIgnored private let clipboard: any ClipboardProtocol
    @ObservationIgnored private let searchTimeout: Double

    private enum Strings {
        static let defaultHashtag = "travel"
        static let onePost = "1 post".localized()
        static let postCount = "%d posts".localized()
    }

    private enum Constants {
        static let searchTimeout: Double = 15
        static let topHashtagsLimit = 10
    }

    private(set) var topHashtags: [RankedHashtag] = []
    private(set) var postCards: [HashtagPostCard] = []
    private(set) var analyzedPostCount = 0

    var loading = true
    var couldNotReachInstagram = false
    var hashtagEntry = ""

    private(set) var hasSearched = false

    var hasNoResults: Bool {
        hasSearched && !couldNotReachInstagram && topHashtags.isEmpty && postCards.isEmpty
    }

    private var searchedHashtag = ""
    private var lastSearchedHashtag = Strings.defaultHashtag
    private var searchGeneration = 0

    init(
        gateway: any ConnectedInsightsGatewayProtocol,
        hashtagRepository: any HashtagRepositoryProtocol,
        clipboard: any ClipboardProtocol = UIPasteboard.general,
        searchTimeout: Double = Constants.searchTimeout
    ) {
        self.gateway = gateway
        self.hashtagRepository = hashtagRepository
        self.clipboard = clipboard
        self.searchTimeout = searchTimeout
    }

    func loadDefaultFeed() async {
        await runSearch(hashtag: Strings.defaultHashtag)
    }

    @discardableResult
    func submitSearch() async -> SearchSubmission {
        let entryAsTyped = hashtagEntry.trimmingCharacters(in: .whitespacesAndNewlines)
        let hashtag = entryAsTyped.filter { $0 != "#" }
        guard !hashtag.isEmpty, hashtag != searchedHashtag else { return .ignored }

        searchedHashtag = hashtag
        hashtagRepository.recordSearch(entryAsTyped)
        await runSearch(hashtag: hashtag)
        return .started
    }

    func retry() async {
        await runSearch(hashtag: lastSearchedHashtag)
    }

    var canCopyTopHashtags: Bool {
        !topHashtags.isEmpty
    }

    func copyTopHashtags() {
        guard canCopyTopHashtags else { return }
        clipboard.string = topHashtags.map(\.name).joined(separator: " ")
    }

    func copyHashtag(named name: String) {
        clipboard.string = name
    }

    func makeSavedHashtagsViewModel() -> SavedHashtagsViewModel {
        SavedHashtagsViewModel(repository: hashtagRepository)
    }
}

// MARK: - Cloud display

extension SmartGViewModel {
    var cloudHashtags: [CloudHashtag] {
        let mostUsedPostCount = topHashtags.map(\.postCount).max() ?? 0
        return topHashtags.map { hashtag in
            CloudHashtag(
                name: hashtag.name,
                postCount: hashtag.postCount,
                prominence: TagProminence(postCount: hashtag.postCount, mostUsedPostCount: mostUsedPostCount),
                accessibilityLabel: "\(hashtag.name), \(postCountText(hashtag.postCount))")
        }
    }

    var analyzedPostsText: String {
        postCountText(analyzedPostCount)
    }

    private func postCountText(_ count: Int) -> String {
        count == 1 ? Strings.onePost : String(format: Strings.postCount, count)
    }
}

// MARK: - Searching

extension SmartGViewModel {
    private func runSearch(hashtag: String) async {
        searchGeneration += 1
        let generation = searchGeneration
        lastSearchedHashtag = hashtag
        loading = true
        couldNotReachInstagram = false

        do {
            try await withThrowingTimeout(seconds: searchTimeout) { [self] in
                try await loadPostsOnMainActor(hashtag: hashtag, generation: generation)
            }
        } catch is CancellationError {
            return
        } catch {
            guard isLatestSearch(generation) else { return }
            AppLogger.insights.error("Hashtag search failed: \(error.localizedDescription, privacy: .private)")
            showFailure(error)
        }
        guard isLatestSearch(generation) else { return }
        loading = false
    }

    private func isLatestSearch(_ generation: Int) -> Bool {
        generation == searchGeneration
    }

    private func loadPostsOnMainActor(hashtag: String, generation: Int) async throws {
        let interval = AppLogger.signposter.beginInterval("HashtagSearch")
        defer { AppLogger.signposter.endInterval("HashtagSearch", interval) }

        let posts = try await gateway.searchHashtag(searchedHashtag: hashtag)
        try Task.checkCancellation()
        guard isLatestSearch(generation) else { return }
        apply(posts)
        hasSearched = true
    }

    private func apply(_ posts: [InstagramPost]) {
        topHashtags = HashtagRanking.rank(captions: posts.map(\.caption), limit: Constants.topHashtagsLimit)
        postCards = HashtagPostCard.cards(from: posts)
        analyzedPostCount = posts.count
    }

    private func showFailure(_ error: Error) {
        hasSearched = true
        if Self.isConnectivityFailure(error) {
            showConnectionFailure()
        } else {
            showNoResults()
        }
    }

    private func showConnectionFailure() {
        couldNotReachInstagram = true
    }

    private func showNoResults() {
        topHashtags = []
        postCards = []
        analyzedPostCount = 0
    }

    private static func isConnectivityFailure(_ error: Error) -> Bool {
        if error is TimedOutError { return true }
        if case InstagramGraphServiceError.networkError = error { return true }
        return false
    }
}
