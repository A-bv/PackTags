import Testing
import UIKit
@testable import PackTags

@Suite @MainActor struct PackListViewModelTests {

    private func makeSUT(
        content: String? = "#a #b #c",
        clipboard: FakeClipboard = FakeClipboard(),
        navigation: PackListNavigation = PackListNavigation(editTheme: { _, _, _ in })
    ) throws -> (PackListViewModel, FakeSettings) {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let theme = try repository.add(name: nil, content: content, image: nil, thumbnail: nil)
        let settings = FakeSettings()
        let viewModel = PackListViewModel(
            theme: theme,
            repository: repository,
            settings: settings,
            clipboard: clipboard,
            navigation: navigation)
        return (viewModel, settings)
    }

    @Test(arguments: [false, true])
    func theBarButtons_followTheCover(opensWithACover: Bool) throws {
        let cover = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 300)).jpegData(withCompressionQuality: 1) { _ in }
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let hashtags = (1...60).map { "#tag\($0)" }.joined(separator: " ")
        let theme = try repository.add(name: nil, content: hashtags, image: opensWithACover ? cover : nil, thumbnail: nil)
        var closeTheEditor: ((_ saved: Bool) -> Void)?
        let sut = PackListViewController(style: .plain, viewModel: PackListViewModel(
            theme: theme,
            repository: repository,
            settings: FakeSettings(),
            clipboard: FakeClipboard(),
            navigation: PackListNavigation(editTheme: { _, _, onClose in closeTheEditor = onClose })))
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UINavigationController(rootViewController: sut)
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        var hasGlassButtons: Bool { sut.navigationItem.leftBarButtonItem == nil }
        #expect(hasGlassButtons == opensWithACover)

        sut.tableView(sut.tableView, didSelectRowAt: IndexPath(row: 0, section: 0))
        try repository.update(theme, newCoverImage: cover)
        closeTheEditor?(true)
        #expect(hasGlassButtons, "expected the glass buttons over the new cover")

        sut.tableView.contentOffset.y = 300
        #expect(!hasGlassButtons, "expected the round buttons on the solid bar")

        sut.tableView.contentOffset.y = -sut.tableView.adjustedContentInset.top
        #expect(hasGlassButtons, "expected the glass buttons back over the cover")
    }

    @Test func theThemeTitle_hasTheRoundedLettersOfTheApp() throws {
        let (viewModel, _) = try makeSUT()
        let sut = PackListViewController(style: .plain, viewModel: viewModel)

        sut.loadViewIfNeeded()

        #expect(sut.barTitleFont == .roundedWithFixedSize(21, weight: .bold))
    }

    @Test func copyPack_putsThatPackOnTheClipboard() throws {
        let clipboard = FakeClipboard()
        let (sut, _) = try makeSUT(clipboard: clipboard)
        sut.loadPacks()

        sut.copyPack(at: 1)

        #expect(clipboard.string == sut.packs[1])
    }

    @Test func editTheme_asksTheCoordinatorAndReportsWhenTheEditorCloses() throws {
        var requestedPack: String?
        var closedAfterSave: Bool?
        let (sut, _) = try makeSUT(navigation: PackListNavigation(editTheme: { _, pack, onClose in
            requestedPack = pack
            onClose(true)
        }))

        sut.editTheme(highlighting: "#a #b") { saved in closedAfterSave = saved }

        #expect(requestedPack == "#a #b")
        #expect(closedAfterSave == true)
    }

    @Test func loadPacks_afterTheEditorSaved_showsTheStoredContentAndEditsIt() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let opened = try repository.add(name: "Travel", content: "#a #b", image: nil, thumbnail: nil)
        var themeSentToTheEditor: Theme?
        let sut = PackListViewModel(
            theme: opened,
            repository: repository,
            settings: FakeSettings(),
            clipboard: FakeClipboard(),
            navigation: PackListNavigation(editTheme: { theme, _, _ in themeSentToTheEditor = theme }))
        var saved = opened
        saved.content = "#a #b #sun"
        try repository.update(saved)

        sut.loadPacks()
        sut.editTheme(highlighting: nil) { _ in }

        #expect(sut.packs == ["#a #b", "#sun"])
        #expect(themeSentToTheEditor?.content == "#a #b #sun")
    }

    @Test func copyPack_ignoresAnIndexOutsideThePacks() throws {
        let clipboard = FakeClipboard()
        let (sut, _) = try makeSUT(clipboard: clipboard)
        sut.loadPacks()

        sut.copyPack(at: 9)

        #expect(clipboard.string == nil)
    }

    @Test func loadPacks_chunksContentByTagsPerPack() throws {
        let (sut, _) = try makeSUT()
        sut.loadPacks()
        #expect(sut.packs == ["#a #b", "#c"])
    }

    @Test func packRow_exposesFirstTagAndCountPerPack() throws {
        let (sut, _) = try makeSUT()
        sut.loadPacks()

        #expect(sut.packRow(at: 0)?.firstTag == "#a")
        #expect(sut.packRow(at: 0)?.count == String(format: "%d hashtags".localized(), 2))
        #expect(sut.packRow(at: 1)?.firstTag == "#c")
        #expect(sut.packRow(at: 1)?.count == "1 hashtag".localized())
    }

    @Test func packRow_withStaleIndex_isNil() throws {
        let (sut, _) = try makeSUT()
        sut.loadPacks()
        #expect(sut.packRow(at: 9) == nil)
    }

    @Test func aThemeWithoutHashtags_hasNoPackWhenItIsReopened() throws {
        let (sut, _) = try makeSUT(content: "#sea")
        sut.loadPacks()

        try sut.deletePack(at: 0)
        sut.loadPacks()

        #expect(sut.packs.isEmpty)
        #expect(sut.packRow(at: 0) == nil)
    }

    @Test func postCopyAction_respectsKeepPacksOrderAndRedirectSettings() throws {
        let (sut, settings) = try makeSUT()
        settings.keepPacksOrder = true
        settings.openInstagramAfterCopy = true
        settings.instagramUsername = "packtags"

        let action = sut.postCopyAction()

        #expect(action.shouldMovePackToBottom == false)
        #expect(action.instagramAppURL == "instagram://user?username=packtags")
        #expect(action.instagramWebURL == "https://instagram.com/packtags")
    }

    @Test func postCopyAction_withRedirectOff_hasNoLinks() throws {
        let (sut, settings) = try makeSUT()
        settings.openInstagramAfterCopy = false

        #expect(sut.postCopyAction().instagramAppURL == nil)
        #expect(sut.postCopyAction().shouldMovePackToBottom == true)
    }

    @Test func toggleInstagramRedirect_withoutUsername_promptsForIt() throws {
        let (sut, _) = try makeSUT()
        guard case .promptForUsername = sut.toggleInstagramRedirect() else {
            Issue.record("expected promptForUsername")
            return
        }
    }

    @Test func toggleInstagramRedirect_flipsTheSettingBothWays() throws {
        let (sut, settings) = try makeSUT()
        settings.instagramUsername = "packtags"

        guard case .enabled(let enabledName) = sut.toggleInstagramRedirect() else {
            Issue.record("expected enabled")
            return
        }
        #expect(enabledName == "packtags")
        #expect(settings.openInstagramAfterCopy)

        guard case .disabled = sut.toggleInstagramRedirect() else {
            Issue.record("expected disabled")
            return
        }
        #expect(!settings.openInstagramAfterCopy)
    }

    @Test func saveInstagramUsername_trimsAndEnablesRedirect() throws {
        let (sut, settings) = try makeSUT()

        let saved = sut.saveInstagramUsername("  packtags \n")

        #expect(saved == "packtags")
        #expect(settings.instagramUsername == "packtags")
        #expect(settings.openInstagramAfterCopy)
    }

    @Test func deletePack_removesThatPackAndKeepsTheOthersStored() throws {
        let (sut, _) = try makeSUT(content: "#a #b #c #d #e")
        sut.loadPacks()

        try sut.deletePack(at: 1)
        sut.loadPacks()

        #expect(sut.packs == ["#a #b", "#e"])
    }

    @Test func moveCopiedPackToBottom_movesTheCopiedPackEvenAfterAnEarlierPackWasDeleted() throws {
        let (sut, _) = try makeSUT(content: "#a #b #c #d #e #f")
        sut.loadPacks()
        sut.copyPack(at: 1)

        try sut.deletePack(at: 0)
        try sut.moveCopiedPackToBottom()
        sut.loadPacks()

        #expect(sut.packs == ["#e #f", "#c #d"])
    }

    @Test func moveCopiedPackToBottom_keepsEveryPackWhole_whenTheLastOneIsIncomplete() throws {
        let (sut, _) = try makeSUT(content: "#a #b #c #d #e")
        sut.loadPacks()
        sut.copyPack(at: 0)

        try sut.moveCopiedPackToBottom()
        sut.loadPacks()

        #expect(sut.packs == ["#c #d", "#a #b", "#e"])
    }

    @Test func moveCopiedPackToBottom_leavesAnIncompletePackLast() throws {
        let (sut, _) = try makeSUT(content: "#a #b #c #d #e")
        sut.loadPacks()
        sut.copyPack(at: 2)

        try sut.moveCopiedPackToBottom()
        sut.loadPacks()

        #expect(sut.packs == ["#a #b", "#c #d", "#e"])
    }

    @Test func moveCopiedPackToBottom_whenTheCopiedPackWasDeleted_movesNothing() throws {
        let (sut, _) = try makeSUT(content: "#a #b #c #d #e #f")
        sut.loadPacks()
        sut.copyPack(at: 1)

        try sut.deletePack(at: 1)
        try sut.moveCopiedPackToBottom()
        sut.loadPacks()

        #expect(sut.packs == ["#a #b", "#e #f"])
    }

    @Test func deletePack_whenTheSaveFails_keepsThePackOnScreen() throws {
        let context = RefusingContext.inMemory()
        let repository = CoreDataThemeRepository(context: context)
        let theme = try repository.add(name: nil, content: "#a #b #c", image: nil, thumbnail: nil)
        let sut = PackListViewModel(
            theme: theme,
            repository: repository,
            settings: FakeSettings(),
            clipboard: FakeClipboard(),
            navigation: PackListNavigation(editTheme: { _, _, _ in }))
        sut.loadPacks()
        context.refusesToSave = true

        #expect(throws: RefusingContext.SaveRefused.self) { try sut.deletePack(at: 0) }

        #expect(sut.packs == ["#a #b", "#c"])
    }

    @Test func moveCopiedPackToBottom_whenTheSaveFails_keepsThePacksInPlace() throws {
        let context = RefusingContext.inMemory()
        let repository = CoreDataThemeRepository(context: context)
        let theme = try repository.add(name: nil, content: "#a #b #c #d", image: nil, thumbnail: nil)
        let sut = PackListViewModel(
            theme: theme,
            repository: repository,
            settings: FakeSettings(),
            clipboard: FakeClipboard(),
            navigation: PackListNavigation(editTheme: { _, _, _ in }))
        sut.loadPacks()
        sut.copyPack(at: 0)
        context.refusesToSave = true

        #expect(throws: RefusingContext.SaveRefused.self) { try sut.moveCopiedPackToBottom() }

        #expect(sut.packs == ["#a #b", "#c #d"])
    }

    @Test func deletePack_ignoresAnIndexOutsideThePacks() throws {
        let (sut, _) = try makeSUT()
        sut.loadPacks()

        try sut.deletePack(at: 9)

        #expect(sut.packs == ["#a #b", "#c"])
    }

    @Test func instagramUsername_isEmptyUntilSaved_thenGivesTheSavedAccount() throws {
        let (sut, _) = try makeSUT()
        #expect(sut.instagramUsername == "")

        _ = sut.saveInstagramUsername("packtags")

        #expect(sut.instagramUsername == "packtags")
    }
}
