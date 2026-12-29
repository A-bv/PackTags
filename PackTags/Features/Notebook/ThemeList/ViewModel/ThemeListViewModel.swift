import CoreGraphics
import Foundation

final class ThemeListViewModel {
    struct ThemeRow {
        let id: ThemeID
        let name: String?
        let hashtagCountText: String
        let thumbnail: Data?
    }

    struct CardGrid {
        let height: CGFloat
        let topMargin: CGFloat
        let rowSpacing: CGFloat
        let columnWidth: CGFloat
        let captionHeight: CGFloat
    }

    private enum Constants {
        static let rowsPerScreen: CGFloat = 3
        static let smallestPictureHeightToWidth: CGFloat = 0.5
    }

    private enum Strings {
        static let oneHashtag = "1 hashtag".localized()
        static let hashtagCount = "%d hashtags".localized()
    }

    private let repository: any ThemeRepositoryProtocol
    private let settings: any AppSettingsProtocol
    private let navigation: ThemeListNavigation
    private var themes: [Theme] = []
    var onUpdate: (() -> Void)?

    init(repository: any ThemeRepositoryProtocol, settings: any AppSettingsProtocol, navigation: ThemeListNavigation) {
        self.repository = repository
        self.settings = settings
        self.navigation = navigation
    }

    // MARK: - Presentation

    var themeCount: Int { themes.count }

    func themeRow(at index: Int) -> ThemeRow? {
        guard themes.indices.contains(index) else { return nil }
        let theme = themes[index]
        return ThemeRow(
            id: theme.id,
            name: theme.name,
            hashtagCountText: hashtagCountText(of: theme),
            thumbnail: theme.thumbnail)
    }

    var themeIDs: [ThemeID] { themes.map(\.id) }

    func themeRow(withID id: ThemeID) -> ThemeRow? {
        themes.firstIndex { $0.id == id }.flatMap(themeRow(at:))
    }

    static func columns(hasVeryLargeText: Bool) -> Int {
        hasVeryLargeText ? 1 : 2
    }

    static func cardHeight(in grid: CardGrid) -> CGFloat {
        let rowsAndGaps = grid.height - grid.topMargin - grid.rowSpacing * Constants.rowsPerScreen
        let fittingRows = rowsAndGaps / Constants.rowsPerScreen
        let smallestCard = grid.columnWidth * Constants.smallestPictureHeightToWidth + grid.captionHeight
        return max(fittingRows, smallestCard)
    }

    private func hashtagCountText(of theme: Theme) -> String {
        let count = HashtagParser.parse(theme.content ?? "").count
        return count == 1 ? Strings.oneHashtag : String(format: Strings.hashtagCount, count)
    }

    // MARK: - Navigation intents

    func selectTheme(at index: Int) {
        guard themes.indices.contains(index) else { return }
        navigation.selectTheme(themes[index])
    }

    func createTheme() { navigation.createTheme { [weak self] in self?.loadThemes() } }
    func openSettings() { navigation.openSettings() }
    func openAnalytics() { navigation.openAnalytics() }
    func openSmartG() {
        navigation.openSmartG { [weak self] in self?.loadThemes() }
    }

    // MARK: - Onboarding

    var shouldShowOnboarding: Bool {
        !settings.hasSeenOnboarding
    }

    func consumeFirstTimeTipsAlert() -> Bool {
        guard !settings.tipsAlertShown else { return false }
        settings.tipsAlertShown = true
        return true
    }

    // MARK: - Data

    func loadThemes() {
        themes = repository.fetchAll()
        onUpdate?()
    }

    func applyOrder(_ orderedIDs: [ThemeID]) throws {
        let themesByID = Dictionary(uniqueKeysWithValues: themes.map { ($0.id, $0) })
        let reordered = orderedIDs.compactMap { themesByID[$0] }
        guard reordered.count == themes.count, reordered != themes else { return }
        try repository.reorder(reordered)
        themes = reordered
    }

    func deleteTheme(at index: Int) throws {
        guard themes.indices.contains(index) else { return }
        try repository.delete(themes[index])
        themes.remove(at: index)
    }
}
