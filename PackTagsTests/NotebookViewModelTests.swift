import TapTagKit
import Testing
import UIKit
import CoreData
@testable import PackTags

// MARK: - ThemeListViewModel

@Suite @MainActor struct ThemeListViewModelTests {

    private final class FakeSettings: AppSettingsProtocol {
        var hasSeenOnboarding = false
        var tipsAlertShown = false
        var tagsPerPack = 30
        var saveAndShuffle = false
        var keepPacksOrder = false
        var openInstagramAfterCopy = false
        var instagramUsername: String?
        var pressedFacebookLoginButton = false
        var setupInfoShown = false
    }

    private func noopNavigation(
        selectTheme: @escaping (Theme) -> Void = { _ in },
        createTheme: @escaping (@escaping () -> Void) -> Void = { _ in },
        openSettings: @escaping () -> Void = {},
        openAnalytics: @escaping () -> Void = {},
        openSmartG: @escaping (@escaping () -> Void) -> Void = { _ in }
    ) -> ThemeListNavigation {
        ThemeListNavigation(
            selectTheme: selectTheme,
            createTheme: createTheme,
            openSettings: openSettings,
            openAnalytics: openAnalytics,
            openSmartG: openSmartG)
    }

    @Test func themes_takeTheWholeWidthWithVeryLargeText() {
        #expect(ThemeListViewModel.columns(hasVeryLargeText: true) == 1)
        #expect(ThemeListViewModel.columns(hasVeryLargeText: false) == 2)
    }

    @Test func cardHeight_fitsThreeRowsInTheVisibleGrid() {
        let grid = ThemeListViewModel.CardGrid(
            height: 680, topMargin: 20, rowSpacing: 20, columnWidth: 160, captionHeight: 40)

        let card = ThemeListViewModel.cardHeight(in: grid)

        #expect(card == 200)
        #expect(grid.topMargin + 3 * (card + grid.rowSpacing) == grid.height)
    }

    @Test func cardHeight_keepsAPictureHalfAsTallAsWide_whenTheGridIsTooShort() {
        let grid = ThemeListViewModel.CardGrid(
            height: 200, topMargin: 20, rowSpacing: 20, columnWidth: 160, captionHeight: 40)

        #expect(ThemeListViewModel.cardHeight(in: grid) == 120)
    }

    private func makeSUT(navigation: ThemeListNavigation? = nil) -> (viewModel: ThemeListViewModel, repository: CoreDataThemeRepository) {
        let persistence = PersistenceController(inMemory: true)
        let repository = CoreDataThemeRepository(context: persistence.viewContext)
        return (
            ThemeListViewModel(
                repository: repository,
                settings: FakeSettings(),
                navigation: navigation ?? noopNavigation()),
            repository)
    }

    private func makeSUTWithSettings() -> (ThemeListViewModel, FakeSettings) {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let settings = FakeSettings()
        return (ThemeListViewModel(repository: repository, settings: settings, navigation: noopNavigation()), settings)
    }

    private func names(_ sut: ThemeListViewModel) -> [String?] {
        (0..<sut.themeCount).map { sut.themeRow(at: $0)?.name }
    }

    private func seedThemes(_ names: [String], in repository: CoreDataThemeRepository) throws {
        for name in names {
            try repository.add(name: name, content: nil, image: nil, thumbnail: nil)
        }
    }

    @Test func shouldShowOnboarding_followsTheSettingsFlag() {
        let (sut, settings) = makeSUTWithSettings()
        #expect(sut.shouldShowOnboarding)

        settings.hasSeenOnboarding = true
        #expect(!sut.shouldShowOnboarding)
    }

    @Test func consumeFirstTimeTipsAlert_returnsTrueExactlyOnce() {
        let (sut, settings) = makeSUTWithSettings()

        #expect(sut.consumeFirstTimeTipsAlert())
        #expect(settings.tipsAlertShown)
        #expect(!sut.consumeFirstTimeTipsAlert())
    }

    @Test func loadThemes_populatesRowsAndNotifies() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A", "B"], in: repository)

        var didNotify = false
        sut.onUpdate = { didNotify = true }
        sut.loadThemes()

        #expect(didNotify)
        #expect(names(sut) == ["A", "B"])
    }

    @Test func themeRow_exposesNameAndIsNilForStaleIndex() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A"], in: repository)
        sut.loadThemes()

        #expect(sut.themeRow(at: 0)?.name == "A")
        #expect(sut.themeRow(at: 9) == nil)
    }

    @Test func selectTheme_atValidIndex_firesActionWithThatTheme() throws {
        var selected: Theme?
        let (sut, repository) = makeSUT(navigation: noopNavigation(selectTheme: { selected = $0 }))
        try seedThemes(["A", "B"], in: repository)
        sut.loadThemes()

        sut.selectTheme(at: 1)

        #expect(selected?.name == "B")
    }

    @Test func selectTheme_atInvalidIndex_doesNotFire() {
        var fired = false
        let (sut, _) = makeSUT(navigation: noopNavigation(selectTheme: { _ in fired = true }))

        sut.selectTheme(at: 0)

        #expect(!fired)
    }

    @Test func createTheme_firesNavigation() {
        var fired = false
        let (sut, _) = makeSUT(navigation: noopNavigation(createTheme: { _ in fired = true }))

        sut.createTheme()

        #expect(fired)
    }

    @Test func openSettings_firesNavigation() {
        var fired = false
        let (sut, _) = makeSUT(navigation: noopNavigation(openSettings: { fired = true }))

        sut.openSettings()

        #expect(fired)
    }

    @Test func openAnalytics_firesNavigation() {
        var fired = false
        let (sut, _) = makeSUT(navigation: noopNavigation(openAnalytics: { fired = true }))

        sut.openAnalytics()

        #expect(fired)
    }

    @Test func openSmartG_firesNavigation() {
        var fired = false
        let (sut, _) = makeSUT(navigation: noopNavigation(openSmartG: { _ in fired = true }))

        sut.openSmartG()

        #expect(fired)
    }

    @Test func openSmartG_reloadsTheThemes_whenSmartHashtagsCloses() throws {
        var closeSmartG: () -> Void = {}
        let (sut, repository) = makeSUT(navigation: noopNavigation(openSmartG: { onClose in closeSmartG = onClose }))
        sut.loadThemes()
        sut.openSmartG()

        try repository.add(name: "#travel", content: "#sea", image: nil, thumbnail: nil)
        closeSmartG()

        #expect(sut.themeCount == 1)
    }

    @Test func applyOrder_persistsTheNewOrder() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A", "B", "C"], in: repository)
        sut.loadThemes()
        let ids = sut.themeIDs

        try sut.applyOrder([ids[1], ids[2], ids[0]])

        #expect(names(sut) == ["B", "C", "A"])
        #expect(repository.fetchAll().compactMap(\.name) == ["B", "C", "A"])
    }

    @Test func applyOrder_ignoresAnOrderMissingThemes() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A", "B"], in: repository)
        sut.loadThemes()

        try sut.applyOrder([sut.themeIDs[1]])

        #expect(names(sut) == ["A", "B"])
    }

    @Test func availableMoves_leaveOutEarlierForTheFirstThemeAndLaterForTheLast() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A", "B", "C"], in: repository)
        sut.loadThemes()

        #expect(sut.themeIDs.map(sut.availableMoves) == [[.later], [.earlier, .later], [.earlier]])
    }

    @Test func availableMoves_ofTheOnlyTheme_areNone() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A"], in: repository)
        sut.loadThemes()

        #expect(sut.availableMoves(for: sut.themeIDs[0]).isEmpty)
    }

    @Test(arguments: [(ThemeListViewModel.Move.earlier, ["B", "A", "C"], 1), (.later, ["A", "C", "B"], 3)])
    func movingATheme_swapsItWithItsNeighborAndSaysItsNewPosition(
        move: ThemeListViewModel.Move, expected: [String], position: Int
    ) throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A", "B", "C"], in: repository)
        sut.loadThemes()
        let moved = sut.themeIDs[1]

        try sut.applyOrder(sut.order(moving: moved, move))

        #expect(repository.fetchAll().compactMap(\.name) == expected)
        #expect(sut.spokenPosition(of: moved) == String(format: "Position %1$d of %2$d".localized(), position, 3))
    }

    @Test func aTheme_offersTheMovesThatFitItsPlace_thenDelete() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A", "B", "C"], in: repository)
        let themeList = ThemeListViewController(viewModel: sut)
        themeList.loadViewIfNeeded()
        let first = sut.themeIDs[0]
        let (earlier, later, delete) = ("Move earlier".localized(), "Move later".localized(), "Delete".localized())
        #expect(themeList.actions(for: first).map(\.title) == [later, delete])

        themeList.actions(for: first)[0].perform()

        #expect(names(sut) == ["B", "A", "C"])
        #expect(themeList.actions(for: first).map(\.title) == [earlier, later, delete])
    }

    @Test func themeRow_countsTheHashtagsOfTheTheme() throws {
        let (sut, repository) = makeSUT()
        try repository.add(name: "One", content: "#travel", image: nil, thumbnail: nil)
        try repository.add(name: "Two", content: "#travel #sea", image: nil, thumbnail: nil)
        sut.loadThemes()

        #expect(sut.themeRow(at: 0)?.hashtagCountText == "1 hashtag")
        #expect(sut.themeRow(at: 1)?.hashtagCountText == "2 hashtags")
    }

    @Test func deleteTheme_removesItFromRepository() throws {
        let (sut, repository) = makeSUT()
        try seedThemes(["A", "B"], in: repository)
        sut.loadThemes()

        try sut.deleteTheme(at: 0)

        #expect(names(sut) == ["B"])
        #expect(repository.fetchAll().count == 1)
    }

    @Test func deleteTheme_whenTheSaveFails_keepsTheThemeInTheList() throws {
        let context = RefusingContext.inMemory()
        let repository = CoreDataThemeRepository(context: context)
        try seedThemes(["A", "B"], in: repository)
        let sut = ThemeListViewModel(repository: repository, settings: FakeSettings(), navigation: noopNavigation())
        sut.loadThemes()
        context.refusesToSave = true

        #expect(throws: RefusingContext.SaveRefused.self) { try sut.deleteTheme(at: 0) }

        #expect(names(sut) == ["A", "B"])
    }

    @Test func applyOrder_whenTheSaveFails_keepsTheFormerOrder() throws {
        let context = RefusingContext.inMemory()
        let repository = CoreDataThemeRepository(context: context)
        try seedThemes(["A", "B"], in: repository)
        let sut = ThemeListViewModel(repository: repository, settings: FakeSettings(), navigation: noopNavigation())
        sut.loadThemes()
        context.refusesToSave = true

        #expect(throws: RefusingContext.SaveRefused.self) { try sut.applyOrder(sut.themeIDs.reversed()) }

        #expect(names(sut) == ["A", "B"])
    }

    @Test func deleteTheme_withInvalidIndex_doesNothing() throws {
        let (sut, _) = makeSUT()
        try sut.deleteTheme(at: 5)
        #expect(sut.themeCount == 0)
    }
}

// MARK: - PackListViewModel

@Suite @MainActor struct PackListViewModelTests {

    private final class FakeSettings: AppSettingsProtocol {
        var hasSeenOnboarding = false
        var tipsAlertShown = false
        var tagsPerPack = 2
        var saveAndShuffle = false
        var keepPacksOrder = false
        var openInstagramAfterCopy = false
        var instagramUsername: String?
        var pressedFacebookLoginButton = false
        var setupInfoShown = false
    }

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

// MARK: - ThemeEditorViewModel

@Suite @MainActor struct ThemeEditorViewModelTests {

    private final class FakeSettings: AppSettingsProtocol {
        var hasSeenOnboarding = false
        var tipsAlertShown = false
        var tagsPerPack = 2
        var saveAndShuffle = false
        var keepPacksOrder = false
        var openInstagramAfterCopy = false
        var instagramUsername: String?
        var pressedFacebookLoginButton = false
        var setupInfoShown = false
    }

    private func makeSUT(theme: Theme? = nil) -> ThemeEditorViewModel {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        return ThemeEditorViewModel(theme: theme, repository: repository, settings: FakeSettings(), navigation: .ignored)
    }

    @Test func screenTitle_isTheThemeName_orNewThemeUntilItHasOne() {
        let sut = makeSUT()
        #expect(sut.screenTitle == "New Theme".localized())

        sut.themeTitle = "Travel"
        #expect(sut.screenTitle == "Travel")
    }

    @Test func hashtagCountText_followsTheText() {
        let sut = makeSUT()

        sut.countHashtags(in: "#sea and #sun")
        #expect(sut.hashtagCountText == String(format: "%d hashtags".localized(), 2))

        sut.countHashtags(in: "#sea")
        #expect(sut.hashtagCountText == "1 hashtag".localized())
    }

    @Test func voiceOver_staysInTheTextWhileTyping() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let theme = try repository.add(name: "Food", content: "#a #b", image: nil, thumbnail: nil)
        let editor = ThemeEditorViewController(viewModel: ThemeEditorViewModel(
            theme: theme, repository: repository, settings: FakeSettings(), navigation: .ignored))
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = editor
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        let textArea = try #require(editor.view.subviews.compactMap { $0 as? WholeLinesView }.first)
        let text = try #require(textArea.subviews.compactMap { $0 as? TapTextView }.first)
        #expect(!textArea.accessibilityViewIsModal)

        #expect(text.becomeFirstResponder())
        #expect(textArea.accessibilityViewIsModal)
        #expect(text.accessibilityLabel == nil)

        text.beginSelection()
        #expect(!textArea.accessibilityViewIsModal)

        text.endSelection()
        text.becomeFirstResponder()
        #expect(editor.accessibilityPerformEscape())
        #expect(!text.isFirstResponder)
        #expect(!textArea.accessibilityViewIsModal)
        #expect(text.accessibilityLabel == "Hashtags".localized())
    }

    @Test func hashtags_areNeverCutByTheBorder() {
        let lines = WholeLines(lineHeight: 20)

        #expect(lines.height(fitting: 95) == 80)
        #expect(lines.height(fitting: 5) == 20)
        #expect(lines.offset(nearest: 47) == 40)
        #expect(lines.offset(nearest: -8) == 0)
        #expect(WholeLines(lineHeight: 0).height(fitting: 95) == 95)
    }

    @Test func canSave_requiresATitle() {
        let sut = makeSUT()
        #expect(!sut.canSave)

        sut.themeTitle = "Travel"
        #expect(sut.canSave)
    }

    @Test func didClose_afterSaving_tellsTheCoordinatorItSaved() {
        var events: [String] = []
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let sut = ThemeEditorViewModel(
            theme: nil, repository: repository, settings: FakeSettings(),
            navigation: ThemeEditorNavigation(didSave: { events.append("save") }, didCancel: { events.append("cancel") }))

        sut.didClose(afterSaving: true)
        sut.didClose(afterSaving: false)

        #expect(events == ["save", "cancel"])
    }

    @Test func save_createsANewThemeWithSanitizedContent() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let sut = ThemeEditorViewModel(theme: nil, repository: repository, settings: FakeSettings(), navigation: .ignored)
        sut.themeTitle = "Travel"

        try sut.save(rawText: "#sea #sea and some #sun", newCover: nil)

        #expect(repository.fetchAll().count == 1)
        #expect(sut.theme?.name == "Travel")
        #expect(sut.theme?.content == "#sea #sun")
    }

    @Test func hasUnsavedChanges_isFalse_whenTheEditorIsLeftAsItWasOpened() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let theme = try repository.add(name: "Travel", content: "#sea #sun #sky", image: nil, thumbnail: nil)
        let sut = makeSUT(theme: theme)
        let shownText = try #require(sut.contentForDisplay())

        #expect(!sut.hasUnsavedChanges(rawText: shownText, coverChanged: false))
        #expect(!sut.hasUnsavedChanges(rawText: shownText + "\n", coverChanged: false))
        #expect(!makeSUT().hasUnsavedChanges(rawText: "", coverChanged: false))
    }

    @Test func hasUnsavedChanges_isTrue_onceTheTextTitleOrCoverChanged() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let theme = try repository.add(name: "Travel", content: "#sea", image: nil, thumbnail: nil)
        let sut = makeSUT(theme: theme)

        #expect(sut.hasUnsavedChanges(rawText: "#sea #sun", coverChanged: false))
        #expect(sut.hasUnsavedChanges(rawText: "#sea", coverChanged: true))
        sut.themeTitle = "Holiday"
        #expect(sut.hasUnsavedChanges(rawText: "#sea", coverChanged: false))
    }

    @Test func spokenHighlight_namesThePackByItsFirstHashtag() {
        let sut = makeSUT()
        #expect(sut.spokenHighlight(of: "#sea #sun") == String(format: "The pack %@ is highlighted".localized(), "hashtag sea"))
        #expect(sut.spokenHighlight(of: "") == nil)
    }

    @Test func nameAlert_withoutATitle_promptsForAName() {
        let sut = makeSUT()

        let alert = sut.nameAlert

        #expect(alert.title == "New Theme".localized())
        #expect(alert.placeholder == "Enter Name".localized())
    }

    @Test func nameAlert_withATitle_promptsForARename() {
        let sut = makeSUT()
        sut.themeTitle = "Travel"

        let alert = sut.nameAlert

        #expect(alert.title == String(format: "Rename %@".localized(), "Travel"))
        #expect(alert.placeholder == "Enter New Name".localized())
    }

    @Test func contentByPrepending_intoAnEmptyEditor_isTheRecognizedTextAlone() {
        #expect(makeSUT().contentByPrepending(recognizedText: "#sun", to: "") == "#sun")
    }

    @Test func contentByPrepending_ontoExistingText_separatesWithABlankLine() {
        #expect(makeSUT().contentByPrepending(recognizedText: "#sun", to: "#sea") == "#sun\n\n#sea")
    }

    @Test func save_updatesAnExistingTheme_withoutCreatingANewOne() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let existing = try repository.add(name: "Old", content: "#old", image: nil, thumbnail: nil)

        let sut = ThemeEditorViewModel(theme: existing, repository: repository, settings: FakeSettings(), navigation: .ignored)
        sut.themeTitle = "Updated"
        try sut.save(rawText: "#new #new", newCover: nil)

        #expect(repository.fetchAll().count == 1)
        #expect(sut.theme?.name == "Updated")
        #expect(sut.theme?.content == "#new")
    }

    @Test func save_storesImageAndThumbnailData() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let sut = ThemeEditorViewModel(theme: nil, repository: repository, settings: FakeSettings(), navigation: .ignored)
        sut.themeTitle = "Travel"
        let image = Data([0x01, 0x02])
        let thumbnail = Data([0x03])

        try sut.save(rawText: "#sea", newCover: ThemeEditorViewModel.Cover(image: image, thumbnail: thumbnail))

        #expect(try repository.coverImage(of: #require(sut.theme)) == image)
        #expect(sut.theme?.thumbnail == thumbnail)
    }

    @Test func save_withoutANewCover_keepsTheStoredPictureUntouched() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let image = Data([0x01, 0x02])
        let thumbnail = Data([0x03])
        let existing = try repository.add(name: "Travel", content: "#sea", image: image, thumbnail: thumbnail)
        let sut = ThemeEditorViewModel(theme: existing, repository: repository, settings: FakeSettings(), navigation: .ignored)

        try sut.save(rawText: "#sea #sun", newCover: nil)

        #expect(!sut.needsDefaultCover)
        #expect(try repository.coverImage(of: #require(sut.theme)) == image)
        #expect(sut.theme?.thumbnail == thumbnail)
    }

    @Test func save_whenTheSaveFails_keepsTheFormerTheme() throws {
        let context = RefusingContext.inMemory()
        let repository = CoreDataThemeRepository(context: context)
        let existing = try repository.add(name: "Travel", content: "#sea", image: nil, thumbnail: nil)
        let sut = ThemeEditorViewModel(theme: existing, repository: repository, settings: FakeSettings(), navigation: .ignored)
        context.refusesToSave = true

        #expect(throws: RefusingContext.SaveRefused.self) {
            try sut.save(rawText: "#sun", newCover: nil)
        }

        #expect(sut.theme == existing)
    }

    @Test func needsDefaultCover_forANewTheme_andForOneStoredWithoutAPicture() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let withoutPicture = try repository.add(name: "Travel", content: "#sea", image: nil, thumbnail: nil)

        #expect(makeSUT().needsDefaultCover)
        #expect(ThemeEditorViewModel(
            theme: withoutPicture, repository: repository, settings: FakeSettings(), navigation: .ignored).needsDefaultCover)
    }

    @Test func shuffleContent_dedupesAndPreservesTheTagSet() {
        let sut = makeSUT()

        let result = sut.shuffleContent(rawText: "#sea #sea #sun")

        let tags = Set(result.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))
        #expect(tags == ["#sea", "#sun"])
    }

    @Test func contentForDisplay_withNoTheme_isNil() {
        #expect(makeSUT().contentForDisplay() == nil)
    }

    @Test func contentForDisplay_groupsTheContentIntoPacks() throws {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let theme = try repository.add(name: nil, content: "#a #b #c #d", image: nil, thumbnail: nil)
        let settings = FakeSettings()
        settings.tagsPerPack = 2
        let sut = ThemeEditorViewModel(theme: theme, repository: repository, settings: settings, navigation: .ignored)

        #expect(sut.contentForDisplay() == "#a #b\n\n#c #d")
    }
}

extension ThemeEditorNavigation {
    static var ignored: ThemeEditorNavigation { ThemeEditorNavigation(didSave: {}, didCancel: {}) }
}
