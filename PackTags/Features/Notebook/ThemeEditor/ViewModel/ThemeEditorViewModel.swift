import Foundation
import Observation

@Observable
final class ThemeEditorViewModel {
    private let repository: any ThemeRepositoryProtocol
    private let settings: any AppSettingsProtocol
    private let deduplicator: TagDeduplicator
    private let navigation: ThemeEditorNavigation
    private(set) var theme: Theme?
    var themeTitle: String
    var isSelectingHashtags = false
    var isKeyboardOpen = false
    var isSearching = false
    var offersSearch: Bool { isKeyboardOpen && !isSearching }
    private(set) var hashtagCount = 0
    var tagsPerPack: Int { settings.tagsPerPack }
    var isNewTheme: Bool { theme == nil }
    var canSave: Bool { !themeTitle.isEmpty }
    var needsDefaultCover: Bool { theme.flatMap(repository.coverImage(of:)) == nil }

    init(
        theme: Theme?,
        repository: any ThemeRepositoryProtocol,
        settings: any AppSettingsProtocol,
        navigation: ThemeEditorNavigation
    ) {
        self.theme = theme
        self.repository = repository
        self.settings = settings
        self.deduplicator = TagDeduplicator(repository: repository)
        self.navigation = navigation
        self.themeTitle = theme?.name ?? ""
    }

    func contentForDisplay() -> String? {
        guard let content = theme?.content else { return nil }
        return TagPackFormatter.format(content, tagsPerPack: tagsPerPack)
    }

    func hasUnsavedChanges(rawText: String, coverChanged: Bool) -> Bool {
        let shownAtFirst = contentForDisplay() ?? ""
        let textChanged = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
            != shownAtFirst.trimmingCharacters(in: .whitespacesAndNewlines)
        let titleChanged = themeTitle != (theme?.name ?? "")
        return textChanged || titleChanged || coverChanged
    }

    // MARK: - Header

    var screenTitle: String {
        themeTitle.isEmpty ? "New Theme".localized() : themeTitle
    }

    var hashtagCountText: String {
        hashtagCount == 1 ? "1 hashtag".localized() : String(format: "%d hashtags".localized(), hashtagCount)
    }

    func countHashtags(in rawText: String) {
        hashtagCount = HashtagParser.parse(rawText).count
    }

    // MARK: - Naming

    struct NameAlert: Equatable {
        let title: String
        let message: String
        let placeholder: String
    }

    var nameAlert: NameAlert {
        if themeTitle.isEmpty {
            return NameAlert(
                title: "New Theme".localized(),
                message: "",
                placeholder: "Enter Name".localized())
        }
        return NameAlert(
            title: themeTitle,
            message: "Edit Name".localized(),
            placeholder: "Enter New Name".localized())
    }

    // MARK: - VoiceOver

    var spokenEditorName: String {
        let hashtags = "Hashtags".localized()
        return themeTitle.isEmpty ? hashtags : "\(VoiceOver.readingHashtags(in: themeTitle)), \(hashtags)"
    }

    func spokenHighlight(of pack: String) -> String? {
        guard let firstTag = pack.split(separator: " ").first else { return nil }
        return String(
            format: "The pack %@ is highlighted".localized(),
            VoiceOver.readingHashtags(in: String(firstTag)))
    }

    // MARK: - Text recognition

    func contentByPrepending(recognizedText: String, to currentText: String) -> String {
        currentText.isEmpty ? recognizedText : recognizedText + "\n\n" + currentText
    }

    func didClose(afterSaving saved: Bool) {
        if saved {
            navigation.didSave()
        } else {
            navigation.didCancel()
        }
    }

    struct Cover {
        let image: Data?
        let thumbnail: Data?
    }

    func save(rawText: String, newCover: Cover?) throws {
        let text = deduplicator.sanitize(
            rawText: rawText,
            currentThemeContent: theme?.content,
            shuffle: settings.saveAndShuffle)

        if var edited = theme {
            edited.name = themeTitle
            edited.content = text
            if let newCover {
                edited.thumbnail = newCover.thumbnail
            }
            try repository.update(edited, newCoverImage: newCover?.image)
            theme = edited
        } else {
            theme = try repository.add(name: themeTitle, content: text, image: newCover?.image, thumbnail: newCover?.thumbnail)
        }
    }

    func shuffleContent(rawText: String) -> String {
        let cleaned = deduplicator.sanitize(rawText: rawText, currentThemeContent: theme?.content, shuffle: true)
        return TagPackFormatter.format(cleaned, tagsPerPack: tagsPerPack)
    }
}
