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
    @ObservationIgnored private let themeRepository: any ThemeRepositoryProtocol
    @ObservationIgnored private let searchTimeout: Double
    @ObservationIgnored private let askToLogIn: AskToLogIn

    let recentSearches: RecentSearchesViewModel

    private enum Strings {
        static let onePost = "1 post".localized()
        static let postCount = "%d posts".localized()
        static let poolTitleForOnePost = "Hashtags of the top post for #%@".localized()
        static let poolTitle = "Hashtags of the %d top posts for #%@".localized()
        static let emptyPoolTitle = "Hashtags of the top posts".localized()
        static let copyOneHashtag = "Copy 1 hashtag".localized()
        static let copyHashtags = "Copy %d hashtags".localized()
        static let chooseHashtags = "Choose hashtags".localized()
        static let videosLead = "Videos lead the top posts".localized()
        static let carouselsLead = "Carousels lead the top posts".localized()
        static let photosLead = "Photos lead the top posts".localized()
        static let newTheme = "New theme %@".localized()
        static let untitledTheme = "Untitled theme".localized()
        static let savedIn = "Saved in %@".localized()
        static let loading = "Loading...".localized()
        static let loadError = "Couldn't load hashtags.\nCheck your connection and try again.".localized()
        static let noResults = "Oops! Could not find hashtags.\nCheck your entry.".localized()
        static let alreadyInYourThemes = "Already in your themes".localized()
        static let couldNotSave = "Couldn't save".localized()
    }

    private enum Constants {
        static let searchTimeout: Double = 15
        static let topHashtagsLimit = 10
        static let preselectedHashtags = 1...5
    }

    private(set) var topHashtags: [RankedHashtag] = []
    private(set) var selectedHashtagNames: Set<String> = []
    private(set) var analyzedPostCount = 0
    private(set) var resultsHashtag = ""
    private var topPostsSummary: TopPostsSummary?
    private(set) var themes: [Theme] = []
    private(set) var saveConfirmation: String?
    private(set) var saveFailed = false

    var loading = false
    private(set) var failure: InsightsFailure?
    var hashtagEntry = "" {
        didSet { emptyThePoolWhenTheEntryIsCleared() }
    }

    private(set) var hasSearched = false

    var hasNoResults: Bool {
        hasSearched && failure == nil && topHashtags.isEmpty
    }

    private var searchedHashtag = ""
    private var lastEntryAsTyped = ""
    private var searchGeneration = 0

    init(
        gateway: any ConnectedInsightsGatewayProtocol,
        hashtagRepository: any HashtagRepositoryProtocol,
        clipboard: any ClipboardProtocol,
        themeRepository: any ThemeRepositoryProtocol,
        searchTimeout: Double = Constants.searchTimeout,
        askToLogIn: @escaping AskToLogIn = { _ in }
    ) {
        self.gateway = gateway
        self.hashtagRepository = hashtagRepository
        self.clipboard = clipboard
        self.themeRepository = themeRepository
        self.searchTimeout = searchTimeout
        self.askToLogIn = askToLogIn
        recentSearches = RecentSearchesViewModel(repository: hashtagRepository)
    }

    func loadRecentSearches() {
        recentSearches.load()
    }

    func loadThemes() {
        themes = themeRepository.fetchAll()
    }

    func clearEntry() {
        hashtagEntry = ""
    }

    @discardableResult
    func submitSearch() async -> SearchSubmission {
        let entryAsTyped = hashtagEntry.trimmingCharacters(in: .whitespacesAndNewlines)
        let hashtag = Self.hashtag(in: entryAsTyped)
        guard !hashtag.isEmpty, hashtag != searchedHashtag else { return .ignored }

        searchedHashtag = hashtag
        await runSearch(entryAsTyped: entryAsTyped)
        return .started
    }

    func retry() async {
        await runSearch(entryAsTyped: lastEntryAsTyped)
    }

    func recoverFromFailure() async {
        guard failure == .sessionExpired else { return await retry() }
        askToLogIn { Task { await self.retry() } }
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
        canCopyHashtags ? titleForCopying(count: hashtagsToCopy.count) : Strings.chooseHashtags
    }

    var copyButtonTitlesInEveryState: [String] {
        [Strings.chooseHashtags, titleForCopying(count: 1), titleForCopying(count: topHashtags.count)]
    }

    private func titleForCopying(count: Int) -> String {
        count == 1 ? Strings.copyOneHashtag : String(format: Strings.copyHashtags, count)
    }

    func copyHashtags() {
        guard canCopyHashtags else { return }
        clipboard.string = hashtagsToCopy.map(\.name).joined(separator: " ")
    }

    private var hashtagsToCopy: [RankedHashtag] {
        topHashtags.filter { selectedHashtagNames.contains($0.name) }
    }
}

// MARK: - Save to a theme

extension SmartGViewModel {
    var newThemeTitle: String {
        String(format: Strings.newTheme, newThemeName)
    }

    func title(of theme: Theme) -> String {
        theme.name ?? Strings.untitledTheme
    }

    func saveSelection(to theme: Theme) {
        let added = hashtagsNotYetSaved(currentThemeContent: theme.content)
        guard !added.isEmpty else { return confirmNothingNewWasSaved() }
        var updated = theme
        updated.content = ([theme.content].compactMap { $0 } + added).joined(separator: " ")
        save(in: title(of: updated)) { try themeRepository.update(updated) }
    }

    func saveSelectionInNewTheme() {
        let added = hashtagsNotYetSaved(currentThemeContent: nil)
        guard !added.isEmpty else { return confirmNothingNewWasSaved() }
        save(in: newThemeName) {
            try themeRepository.add(name: newThemeName, content: added.joined(separator: " "), image: nil, thumbnail: nil)
        }
    }

    var saveSymbolName: String {
        saveFailed ? "exclamationmark.circle" : "checkmark.circle"
    }

    func clearSaveConfirmation() {
        saveConfirmation = nil
    }

    private var newThemeName: String {
        "#\(resultsHashtag)"
    }

    private func hashtagsNotYetSaved(currentThemeContent: String?) -> [String] {
        let alreadyInTheme = HashtagParser.comparableTags(in: currentThemeContent)
        let selection = hashtagsToCopy.map(\.name).joined(separator: " ")
        let notStoredElsewhere = TagDeduplicator(repository: themeRepository)
            .sanitize(rawText: selection, currentThemeContent: currentThemeContent, shuffle: false)
        return HashtagParser.parse(notStoredElsewhere).filter { !alreadyInTheme.contains(HashtagParser.comparable($0)) }
    }

    private func save(in themeName: String, _ store: () throws -> Void) {
        do {
            try store()
            confirmSaved(in: themeName)
        } catch {
            saveFailed = true
            saveConfirmation = Strings.couldNotSave
        }
    }

    private func confirmSaved(in themeName: String) {
        loadThemes()
        saveFailed = false
        saveConfirmation = String(format: Strings.savedIn, themeName)
    }

    private func confirmNothingNewWasSaved() {
        saveFailed = false
        saveConfirmation = Strings.alreadyInYourThemes
    }
}

// MARK: - Format tip

extension SmartGViewModel {
    var formatTip: FormatTip? {
        guard let format = topPostsSummary?.mostCommonFormat else { return nil }
        return FormatTip(text: tipText(for: format), systemImageName: symbolName(of: format))
    }

    private func tipText(for format: TopPostsSummary.Format) -> String {
        switch format {
        case .videos: return Strings.videosLead
        case .carousels: return Strings.carouselsLead
        case .photos: return Strings.photosLead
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
                accessibilityLabel: VoiceOver.readingHashtags(in: "\(hashtag.name), \(postCountText(hashtag.postCount))"))
        }
    }

    var poolTitle: String {
        guard !topHashtags.isEmpty else { return Strings.emptyPoolTitle }
        return analyzedPostCount == 1
            ? String(format: Strings.poolTitleForOnePost, resultsHashtag)
            : String(format: Strings.poolTitle, analyzedPostCount, resultsHashtag)
    }

    var spokenPool: String? {
        guard !topHashtags.isEmpty else { return nil }
        let hashtags = hashtagsToCopy.map(\.name).joined(separator: ", ")
        return VoiceOver.readingHashtags(in: "\(poolTitle). \(hashtags)")
    }

    var failureMessage: String? {
        failure?.message(whenOffline: Strings.loadError)
    }

    var spokenSearchState: String? {
        if loading { return Strings.loading }
        if let failureMessage { return failureMessage }
        if hasNoResults { return Strings.noResults }
        return topHashtags.isEmpty ? nil : poolTitle
    }

    private func postCountText(_ count: Int) -> String {
        count == 1 ? Strings.onePost : String(format: Strings.postCount, count)
    }
}

// MARK: - Searching

extension SmartGViewModel {
    private func runSearch(entryAsTyped: String) async {
        searchGeneration += 1
        let generation = searchGeneration
        lastEntryAsTyped = entryAsTyped
        loading = true
        failure = nil

        do {
            try await withThrowingTimeout(seconds: searchTimeout) { [self] in
                try await loadPostsOnMainActor(entryAsTyped: entryAsTyped, generation: generation)
            }
        } catch is CancellationError {
            guard isLatestSearch(generation) else { return }
            searchedHashtag = ""
        } catch {
            guard isLatestSearch(generation) else { return }
            AppLogger.insights.error("Hashtag search failed: \(error.localizedDescription, privacy: .private)")
            showFailure(error)
        }
        guard isLatestSearch(generation) else { return }
        loading = false
    }

    private static func hashtag(in entry: String) -> String {
        entry.filter { $0 != "#" }
    }

    private func isLatestSearch(_ generation: Int) -> Bool {
        generation == searchGeneration
    }

    private func loadPostsOnMainActor(entryAsTyped: String, generation: Int) async throws {
        let interval = AppLogger.signposter.beginInterval("HashtagSearch")
        defer { AppLogger.signposter.endInterval("HashtagSearch", interval) }

        let hashtag = Self.hashtag(in: entryAsTyped)
        let posts = try await searchCountingTowardsTheQuota(hashtag, entryAsTyped: entryAsTyped)
        try Task.checkCancellation()
        guard isLatestSearch(generation) else { return }
        apply(posts)
        resultsHashtag = hashtag
        hasSearched = true
    }

    private func searchCountingTowardsTheQuota(_ hashtag: String, entryAsTyped: String) async throws -> [InstagramPost] {
        do {
            let posts = try await gateway.searchHashtag(searchedHashtag: hashtag)
            recordSearch(entryAsTyped)
            return posts
        } catch {
            if !InsightsFailure.happenedBeforeTheSearch(error) { recordSearch(entryAsTyped) }
            throw error
        }
    }

    private func recordSearch(_ entryAsTyped: String) {
        hashtagRepository.recordSearch(entryAsTyped)
        recentSearches.load()
    }

    private func apply(_ posts: [InstagramPost]) {
        topHashtags = HashtagRanking.rank(captions: posts.map(\.caption), limit: Constants.topHashtagsLimit)
        analyzedPostCount = posts.count
        topPostsSummary = TopPostsSummary(posts: posts)
        selectedHashtagNames = Set(topHashtags.prefix(preselectedCount).map(\.name))
    }

    private var preselectedCount: Int {
        let allowed = Constants.preselectedHashtags
        return min(max(topPostsSummary?.hashtagsPerPost ?? 0, allowed.lowerBound), allowed.upperBound)
    }

    private func showFailure(_ error: Error) {
        hasSearched = true
        if InsightsFailure.isUnknownHashtag(error) {
            showNoResults()
        } else {
            failure = InsightsFailure(error)
        }
    }

    private func showNoResults() {
        selectedHashtagNames = []
        topHashtags = []
        analyzedPostCount = 0
        topPostsSummary = nil
    }

    private func emptyThePoolWhenTheEntryIsCleared() {
        guard hashtagEntry.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, hasSearched || loading else { return }
        searchGeneration += 1
        loading = false
        failure = nil
        hasSearched = false
        searchedHashtag = ""
        saveConfirmation = nil
        showNoResults()
    }
}
