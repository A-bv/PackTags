import SwiftUI
import ConnectedInsights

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

    let recentSearches: RecentSearchesViewModel

    private enum Strings {
        static let defaultHashtag = "travel"
        static let onePost = "1 post".localized()
        static let postCount = "%d posts".localized()
        static let poolTitleForOnePost = "Hashtags of the top post for #%@".localized()
        static let poolTitle = "Hashtags of the %d top posts for #%@".localized()
        static let copyOneHashtag = "Copy 1 hashtag".localized()
        static let copyHashtags = "Copy %d hashtags".localized()
        static let copySelected = "Copy %d selected".localized()
        static let copyOneSelected = "Copy 1 selected".localized()
        static let hashtagsPerPost = "Hashtags per post".localized()
        static let typicalLikes = "Typical likes".localized()
        static let topFormat = "Top format".localized()
        static let videos = "Videos".localized()
        static let carousels = "Carousels".localized()
        static let photos = "Photos".localized()
    }

    private enum Constants {
        static let searchTimeout: Double = 15
        static let topHashtagsLimit = 10
    }

    private(set) var topHashtags: [RankedHashtag] = []
    private(set) var selectedHashtagNames: Set<String> = []
    private(set) var postCards: [HashtagPostCard] = []
    private(set) var analyzedPostCount = 0
    private(set) var resultsHashtag = ""
    private var topPostsSummary: TopPostsSummary?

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
        clipboard: any ClipboardProtocol,
        searchTimeout: Double = Constants.searchTimeout
    ) {
        self.gateway = gateway
        self.hashtagRepository = hashtagRepository
        self.clipboard = clipboard
        self.searchTimeout = searchTimeout
        recentSearches = RecentSearchesViewModel(repository: hashtagRepository)
    }

    func loadDefaultFeed() async {
        recentSearches.load()
        await runSearch(hashtag: Strings.defaultHashtag)
    }

    @discardableResult
    func submitSearch() async -> SearchSubmission {
        let entryAsTyped = hashtagEntry.trimmingCharacters(in: .whitespacesAndNewlines)
        let hashtag = entryAsTyped.filter { $0 != "#" }
        guard !hashtag.isEmpty, hashtag != searchedHashtag else { return .ignored }

        searchedHashtag = hashtag
        hashtagRepository.recordSearch(entryAsTyped)
        recentSearches.load()
        await runSearch(hashtag: hashtag)
        return .started
    }

    func retry() async {
        await runSearch(hashtag: lastSearchedHashtag)
    }

    func searchAgain(_ hashtag: String) async {
        hashtagEntry = hashtag
        await submitSearch()
    }
}

// MARK: - Selection and copy

extension SmartGViewModel {
    func toggleSelection(ofHashtagNamed name: String) {
        if selectedHashtagNames.contains(name) {
            selectedHashtagNames.remove(name)
        } else {
            selectedHashtagNames.insert(name)
        }
    }

    var canCopyHashtags: Bool {
        !hashtagsToCopy.isEmpty
    }

    var copyButtonTitle: String {
        selectedHashtagNames.isEmpty
            ? titleForCopyingAllHashtags
            : titleForCopying(selectedCount: selectedHashtagNames.count)
    }

    var copyButtonTitlesInEveryState: [String] {
        [titleForCopyingAllHashtags, titleForCopying(selectedCount: 1), titleForCopying(selectedCount: topHashtags.count)]
    }

    private var titleForCopyingAllHashtags: String {
        topHashtags.count == 1 ? Strings.copyOneHashtag : String(format: Strings.copyHashtags, topHashtags.count)
    }

    private func titleForCopying(selectedCount: Int) -> String {
        selectedCount == 1 ? Strings.copyOneSelected : String(format: Strings.copySelected, selectedCount)
    }

    func copyHashtags() {
        guard canCopyHashtags else { return }
        clipboard.string = hashtagsToCopy.map(\.name).joined(separator: " ")
    }

    private var hashtagsToCopy: [RankedHashtag] {
        guard !selectedHashtagNames.isEmpty else { return topHashtags }
        return topHashtags.filter { selectedHashtagNames.contains($0.name) }
    }
}

// MARK: - Top posts summary

extension SmartGViewModel {
    var topPostFacts: [TopPostFact] {
        guard let summary = topPostsSummary else { return [] }
        let hashtagsFact = summary.hashtagsPerPost.map {
            TopPostFact(id: "hashtags", label: Strings.hashtagsPerPost, value: "\($0)", systemImageName: "number")
        }
        let likesFact = summary.typicalLikes.map {
            TopPostFact(
                id: "likes", label: Strings.typicalLikes,
                value: MetricFormatter.compact(Double($0), noDecimal: true), systemImageName: "heart")
        }
        let formatFact = summary.mostCommonFormat.map {
            TopPostFact(id: "format", label: Strings.topFormat, value: name(of: $0), systemImageName: symbolName(of: $0))
        }
        return [hashtagsFact, likesFact, formatFact].compactMap { $0 }
    }

    private func name(of format: TopPostsSummary.Format) -> String {
        switch format {
        case .videos: return Strings.videos
        case .carousels: return Strings.carousels
        case .photos: return Strings.photos
        }
    }

    private func symbolName(of format: TopPostsSummary.Format) -> String {
        switch format {
        case .videos: return "play.rectangle"
        case .carousels: return "square.stack"
        case .photos: return "photo"
        }
    }
}

// MARK: - Cloud display

extension SmartGViewModel {
    var cloudHashtags: [CloudHashtag] {
        let mostUsedPostCount = topHashtags.map(\.postCount).max() ?? 1
        return topHashtags.map { hashtag in
            CloudHashtag(
                name: hashtag.name,
                isSelected: selectedHashtagNames.contains(hashtag.name),
                prominence: Double(hashtag.postCount) / Double(mostUsedPostCount),
                accessibilityLabel: "\(hashtag.name), \(postCountText(hashtag.postCount))")
        }
    }

    var poolTitle: String {
        analyzedPostCount == 1
            ? String(format: Strings.poolTitleForOnePost, resultsHashtag)
            : String(format: Strings.poolTitle, analyzedPostCount, resultsHashtag)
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
        resultsHashtag = hashtag
        hasSearched = true
    }

    private func apply(_ posts: [InstagramPost]) {
        selectedHashtagNames = []
        topHashtags = HashtagRanking.rank(captions: posts.map(\.caption), limit: Constants.topHashtagsLimit)
        postCards = HashtagPostCard.cards(from: posts)
        analyzedPostCount = posts.count
        topPostsSummary = TopPostsSummary(posts: posts)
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
        selectedHashtagNames = []
        topHashtags = []
        postCards = []
        analyzedPostCount = 0
        topPostsSummary = nil
    }

    private static func isConnectivityFailure(_ error: Error) -> Bool {
        if error is TimedOutError { return true }
        if case InstagramGraphServiceError.networkError = error { return true }
        return false
    }
}
