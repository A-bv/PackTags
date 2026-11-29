import SwiftUI
import InstagramGraph

@MainActor
@Observable
final class SmartGViewModel {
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
    /// How many posts of the searched hashtag the ranking was built from.
    private(set) var analyzedPostCount = 0

    var loading = true
    /// A search threw (network / server / timeout) — distinct from one that found nothing.
    var isErrorState = false
    var hashtagEntry = ""

    private(set) var hasSearched = false

    /// A search completed with nothing to show: likely a mistyped hashtag, not a failure.
    var hasNoResults: Bool { hasSearched && !isErrorState && topHashtags.isEmpty && postCards.isEmpty }

    private var searchedHashtag = ""
    private var lastSearchedHashtag = Strings.defaultHashtag
    /// Bumped per search, so a slow earlier search can tell it's been superseded and not
    /// overwrite a newer one.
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

    /// Returns false when the entry is blank, or unchanged with its results already
    /// showing. A new entry is recorded to the saved-hashtags store as typed (spaces
    /// around it removed), whatever the search outcome, so the weekly quota tracking
    /// matches what the user searched.
    func submitSearch() async -> Bool {
        let typedEntry = hashtagEntry.trimmingCharacters(in: .whitespacesAndNewlines)
        let hashtag = typedEntry.filter { $0 != "#" }
        guard !hashtag.isEmpty, hashtag != searchedHashtag else { return false }

        searchedHashtag = hashtag
        hashtagRepository.recordSearch(typedEntry)
        await runSearch(hashtag: hashtag)
        return true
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

extension SmartGViewModel {
    private func runSearch(hashtag: String) async {
        searchGeneration += 1
        let generation = searchGeneration
        lastSearchedHashtag = hashtag
        loading = true
        isErrorState = false

        do {
            try await withThrowingTimeout(seconds: searchTimeout) { [self] in
                try await loadPosts(hashtag: hashtag, generation: generation)
            }
        } catch is CancellationError {
            return // screen dismissed — leave state untouched
        } catch {
            guard generation == searchGeneration else { return }
            AppLogger.insights.error("Hashtag search failed: \(error.localizedDescription, privacy: .private)")
            hasSearched = true
            // Couldn't reach Instagram → offer retry; any other failure → treat as "no results".
            if Self.isConnectivityFailure(error) {
                isErrorState = true
            } else {
                resetResults()
            }
        }
        guard generation == searchGeneration else { return }
        loading = false
    }

    private static func isConnectivityFailure(_ error: Error) -> Bool {
        if error is TimedOutError { return true }
        if case InstagramGraphServiceError.networkError = error { return true }
        return false
    }

    private func resetResults() {
        topHashtags = []
        postCards = []
        analyzedPostCount = 0
    }

    /// A separate `@MainActor` method, not inlined in the task-group child, so the
    /// non-Sendable `[InstagramPost]` stays out of the child's region analysis — inlining a
    /// non-Sendable collection there trips the region-based isolation checker.
    private func loadPosts(hashtag: String, generation: Int) async throws {
        let interval = AppLogger.signposter.beginInterval("HashtagSearch")
        defer { AppLogger.signposter.endInterval("HashtagSearch", interval) }

        let posts = try await gateway.searchHashtag(searchedHashtag: hashtag)
        try Task.checkCancellation()
        guard generation == searchGeneration else { return } // superseded — drop stale results
        apply(posts)
        hasSearched = true
    }

    private func apply(_ posts: [InstagramPost]) {
        topHashtags = HashtagRanking.rank(captions: posts.map(\.caption), limit: Constants.topHashtagsLimit)
        postCards = HashtagPostCard.cards(from: posts)
        analyzedPostCount = posts.count
    }
}
