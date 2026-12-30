import Foundation
import Observation

@MainActor
@Observable
final class SaveToThemeViewModel {
    private enum Strings {
        static let newTheme = "New theme %@".localized()
        static let untitledTheme = "Untitled theme".localized()
        static let savedIn = "Saved in %@".localized()
        static let alreadyInYourThemes = "Already in your themes".localized()
        static let couldNotSave = "Couldn't save".localized()
    }

    @ObservationIgnored private let repository: any ThemeRepositoryProtocol

    private(set) var themes: [Theme] = []
    private(set) var confirmation: String?
    private(set) var hasFailed = false

    init(repository: any ThemeRepositoryProtocol) {
        self.repository = repository
    }

    var symbolName: String {
        hasFailed ? "exclamationmark.circle" : "checkmark.circle"
    }

    func loadThemes() {
        themes = repository.fetchAll()
    }

    func title(of theme: Theme) -> String {
        theme.name ?? Strings.untitledTheme
    }

    func titleForNewTheme(named name: String) -> String {
        String(format: Strings.newTheme, name)
    }

    func save(_ hashtags: [String], to theme: Theme) {
        let added = hashtagsNotYetSaved(hashtags, currentThemeContent: theme.content)
        guard !added.isEmpty else { return confirmNothingNewWasSaved() }
        var updated = theme
        updated.content = ([theme.content].compactMap { $0 } + added).joined(separator: " ")
        save(in: title(of: updated)) { try repository.update(updated) }
    }

    func save(_ hashtags: [String], inNewThemeNamed name: String) {
        let added = hashtagsNotYetSaved(hashtags, currentThemeContent: nil)
        guard !added.isEmpty else { return confirmNothingNewWasSaved() }
        save(in: name) {
            try repository.add(name: name, content: added.joined(separator: " "), image: nil, thumbnail: nil)
        }
    }

    func clearConfirmation() {
        confirmation = nil
    }

    private func hashtagsNotYetSaved(_ hashtags: [String], currentThemeContent: String?) -> [String] {
        let alreadyInTheme = HashtagParser.comparableTags(in: currentThemeContent)
        let notStoredElsewhere = TagDeduplicator(repository: repository)
            .sanitize(rawText: hashtags.joined(separator: " "), currentThemeContent: currentThemeContent, shuffle: false)
        return HashtagParser.parse(notStoredElsewhere).filter { !alreadyInTheme.contains(HashtagParser.comparable($0)) }
    }

    private func save(in themeName: String, _ store: () throws -> Void) {
        do {
            try store()
            confirmSaved(in: themeName)
        } catch {
            hasFailed = true
            confirmation = Strings.couldNotSave
        }
    }

    private func confirmSaved(in themeName: String) {
        loadThemes()
        hasFailed = false
        confirmation = String(format: Strings.savedIn, themeName)
    }

    private func confirmNothingNewWasSaved() {
        hasFailed = false
        confirmation = Strings.alreadyInYourThemes
    }
}
