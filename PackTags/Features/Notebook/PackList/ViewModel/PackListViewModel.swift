import Foundation

final class PackListViewModel {
    private enum Strings {
        static let oneHashtag = "1 hashtag".localized()
        static let zeroHashtags = "0 hashtags".localized()
        static let hashtagCount = "%d hashtags".localized()
    }

    private enum Constants {
        static let previewedTags = 5
    }

    private let repository: any ThemeRepositoryProtocol
    private let settings: any AppSettingsProtocol
    private let clipboard: any ClipboardProtocol
    private let navigation: PackListNavigation
    private var theme: Theme
    private(set) var packs: [String] = []
    private var copiedPack: String?

    var title: String { theme.name ?? "" }
    var coverImageData: Data? { repository.coverImage(of: theme) }

    init(
        theme: Theme,
        repository: any ThemeRepositoryProtocol,
        settings: any AppSettingsProtocol,
        clipboard: any ClipboardProtocol,
        navigation: PackListNavigation
    ) {
        self.theme = theme
        self.repository = repository
        self.settings = settings
        self.clipboard = clipboard
        self.navigation = navigation
    }

    func loadPacks() {
        theme = repository.theme(withID: theme.id) ?? theme
        guard let content = theme.content else {
            packs = []
            return
        }
        packs = TagPackFormatter.packs(from: content, tagsPerPack: settings.tagsPerPack)
    }

    struct PackRow {
        let firstTag: String?
        let nextTags: String
        let count: String
    }

    func packRow(at index: Int) -> PackRow? {
        guard packs.indices.contains(index) else { return nil }
        let tags = packs[index].components(separatedBy: " ").filter { !$0.isEmpty }

        let count: String
        switch tags.count {
        case 0: count = Strings.zeroHashtags
        case 1: count = Strings.oneHashtag
        default: count = String(format: Strings.hashtagCount, tags.count)
        }
        return PackRow(
            firstTag: tags.first,
            nextTags: tags.dropFirst().prefix(Constants.previewedTags).joined(separator: " "),
            count: count)
    }

    func editTheme(highlighting pack: String?, onClose: @escaping (_ saved: Bool) -> Void) {
        navigation.editTheme(theme, pack, onClose)
    }

    func copyPack(at index: Int) {
        guard packs.indices.contains(index) else { return }
        clipboard.string = packs[index]
        copiedPack = packs[index]
    }

    struct PostCopyAction {
        let shouldMovePackToBottom: Bool
        let instagramAppURL: String?
        let instagramWebURL: String?
    }

    enum InstagramRedirectToggle {
        case promptForUsername
        case enabled(username: String)
        case disabled(username: String)
    }

    func postCopyAction() -> PostCopyAction {
        let username = settings.openInstagramAfterCopy ? (settings.instagramUsername ?? "") : nil
        return PostCopyAction(
            shouldMovePackToBottom: !settings.keepPacksOrder,
            instagramAppURL: username.map { "instagram://user?username=\($0)" },
            instagramWebURL: username.map { "https://instagram.com/\($0)" }
        )
    }

    var instagramUsername: String {
        settings.instagramUsername ?? ""
    }

    func toggleInstagramRedirect() -> InstagramRedirectToggle {
        let username = settings.instagramUsername ?? ""
        guard !username.isEmpty else { return .promptForUsername }

        settings.openInstagramAfterCopy.toggle()
        return settings.openInstagramAfterCopy ? .enabled(username: username) : .disabled(username: username)
    }

    func saveInstagramUsername(_ rawName: String) -> String {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        settings.instagramUsername = name
        settings.openInstagramAfterCopy = true
        return name
    }

    func moveCopiedPackToBottom() throws {
        guard let copiedPack, let index = packs.firstIndex(of: copiedPack) else { return }
        self.copiedPack = nil
        try movePack(at: index)
    }

    func deletePack(at index: Int) throws {
        guard packs.indices.contains(index) else { return }
        var remainingPacks = packs
        remainingPacks.remove(at: index)
        try store(remainingPacks)
    }

    private func movePack(at index: Int) throws {
        var reorderedPacks = packs
        let movedPack = reorderedPacks.remove(at: index)
        reorderedPacks.insert(movedPack, at: indexBelowTheFullPacks(of: reorderedPacks))
        try store(reorderedPacks)
    }

    private func store(_ newPacks: [String]) throws {
        var updated = theme
        updated.content = newPacks.joined(separator: " ")
        try repository.update(updated)
        theme = updated
        packs = newPacks
    }

    private func indexBelowTheFullPacks(of packs: [String]) -> Int {
        guard let lastPack = packs.last, isIncomplete(lastPack) else { return packs.endIndex }
        return packs.endIndex - 1
    }

    private func isIncomplete(_ pack: String) -> Bool {
        pack.components(separatedBy: " ").count < settings.tagsPerPack
    }
}
