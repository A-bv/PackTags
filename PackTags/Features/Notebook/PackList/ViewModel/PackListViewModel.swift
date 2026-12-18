import Foundation

final class PackListViewModel {
    private enum Strings {
        static let oneHashtag = "1 Hashtag".localized()
        static let zeroHashtags = "0 Hashtags".localized()
        static let more = "more".localized()
        static let emptyPackHint = "Tap the Pencil button to add Hashtags.".localized()
    }

    private let repository: any ThemeRepositoryProtocol
    private let settings: any AppSettingsProtocol
    private let clipboard: any ClipboardProtocol
    private let navigation: PackListNavigation
    private var theme: Theme
    private(set) var packs: [String] = []
    private var copiedPack: String?

    var title: String { theme.name ?? "" }
    var coverImageData: Data? { theme.image }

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
        let badge: String
    }

    func packRow(at index: Int) -> PackRow? {
        guard packs.indices.contains(index) else { return nil }
        let tags = packs[index].components(separatedBy: " ").filter { !$0.isEmpty }

        let badge: String
        switch tags.count {
        case 0: badge = " \(Strings.zeroHashtags) "
        case 1: badge = " \(Strings.oneHashtag) "
        case let count: badge = " + \(count - 1) \(Strings.more) "
        }
        return PackRow(firstTag: tags.first, badge: badge)
    }

    func editTheme(highlighting pack: String?, onClose: @escaping (_ saved: Bool) -> Void) {
        navigation.editTheme(theme, pack, onClose)
    }

    func copyPack(at index: Int) {
        guard packs.indices.contains(index) else { return }
        clipboard.string = packs[index]
        copiedPack = packs[index]
    }

    func packDetail(at index: Int) -> String {
        guard packs.indices.contains(index) else { return "" }
        let pack = packs[index]
        return pack.isEmpty ? Strings.emptyPackHint : pack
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

    func moveCopiedPackToBottom() {
        guard let copiedPack, let index = packs.firstIndex(of: copiedPack) else { return }
        self.copiedPack = nil
        movePack(at: index)
    }

    func deletePack(at index: Int) {
        guard packs.indices.contains(index) else { return }
        packs.remove(at: index)
        theme.content = packs.joined(separator: " ")
        repository.update(theme)
    }

    private func movePack(at index: Int) {
        guard packs.indices.contains(index) else { return }
        let element = packs.remove(at: index)
        packs.append(element)
        theme.content = packs.joined(separator: " ")
        repository.update(theme)
    }
}
