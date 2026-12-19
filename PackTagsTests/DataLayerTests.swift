import Testing
import UIKit
import CoreData
@testable import PackTags

// MARK: - CoreDataThemeRepository

@Suite @MainActor struct ThemeRepositoryTests {

    private func makeSUT() -> CoreDataThemeRepository {
        let persistence = PersistenceController(inMemory: true)
        return CoreDataThemeRepository(context: persistence.viewContext)
    }

    @Test func inMemoryStore_loadsWithoutError() {
        let persistence = PersistenceController(inMemory: true)
        #expect(persistence.loadError == nil)
    }

    @Test func destroyStore_wipesPersistedData() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackTagsDestroyTest-\(UUID().uuidString).sqlite")
        defer {
            for suffix in ["", "-wal", "-shm"] {
                try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
            }
        }

        let persistence = PersistenceController(storeURL: url)
        #expect(persistence.loadError == nil)
        let repo = CoreDataThemeRepository(context: persistence.viewContext)
        repo.add(name: "Doomed", content: nil, image: nil, thumbnail: nil)
        #expect(repo.fetchAll().count == 1)

        persistence.destroyStore()

        let reopened = PersistenceController(storeURL: url)
        #expect(CoreDataThemeRepository(context: reopened.viewContext).fetchAll().isEmpty)
    }

    @Test func add_thenFetchAll_returnsTheStoredTheme() {
        let sut = makeSUT()

        sut.add(name: "Travel", content: "#travel #sunset", image: nil, thumbnail: nil)

        let fetched = sut.fetchAll()
        #expect(fetched.count == 1)
        #expect(fetched.first?.name == "Travel")
    }

    @Test func fetchAll_sortsByOrderIndex() {
        let sut = makeSUT()

        let first = sut.add(name: "A", content: nil, image: nil, thumbnail: nil)
        let second = sut.add(name: "B", content: nil, image: nil, thumbnail: nil)
        sut.reorder([second, first])

        #expect(sut.fetchAll().compactMap(\.name) == ["B", "A"])
    }

    @Test func delete_removesThemeFromStore() {
        let sut = makeSUT()
        let theme = sut.add(name: "Doomed", content: nil, image: nil, thumbnail: nil)

        sut.delete(theme)

        #expect(sut.fetchAll().isEmpty)
    }

    @Test func add_appendsEachThemeToTheStore() {
        let sut = makeSUT()
        #expect(sut.fetchAll().isEmpty)

        sut.add(name: "One", content: nil, image: nil, thumbnail: nil)
        sut.add(name: "Two", content: nil, image: nil, thumbnail: nil)

        #expect(sut.fetchAll().compactMap(\.name) == ["One", "Two"])
    }

    @Test func tagsAlreadyStored_returnsOnlyTagsPresentInThemeContent() {
        let sut = makeSUT()
        sut.add(name: nil, content: "#sunset #beach", image: nil, thumbnail: nil)

        let matched = sut.tagsAlreadyStored(tags: ["#sunset", "#mountain"])

        #expect(matched == ["#sunset"])
    }

    @Test func tagsAlreadyStored_withEmptyInput_returnsEmpty() {
        let sut = makeSUT()
        #expect(sut.tagsAlreadyStored(tags: []).isEmpty)
    }
}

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

    private func seedThemes(_ names: [String], in repository: CoreDataThemeRepository) {
        for name in names {
            repository.add(name: name, content: nil, image: nil, thumbnail: nil)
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

    @Test func loadThemes_populatesRowsAndNotifies() {
        let (sut, repository) = makeSUT()
        seedThemes(["A", "B"], in: repository)

        var didNotify = false
        sut.onUpdate = { didNotify = true }
        sut.loadThemes()

        #expect(didNotify)
        #expect(names(sut) == ["A", "B"])
    }

    @Test func themeRow_exposesNameAndIsNilForStaleIndex() {
        let (sut, repository) = makeSUT()
        seedThemes(["A"], in: repository)
        sut.loadThemes()

        #expect(sut.themeRow(at: 0)?.name == "A")
        #expect(sut.themeRow(at: 9) == nil)
    }

    @Test func selectTheme_atValidIndex_firesActionWithThatTheme() {
        var selected: Theme?
        let (sut, repository) = makeSUT(navigation: noopNavigation(selectTheme: { selected = $0 }))
        seedThemes(["A", "B"], in: repository)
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

    @Test func openSmartG_reloadsTheThemes_whenSmartHashtagsCloses() {
        var closeSmartG: () -> Void = {}
        let (sut, repository) = makeSUT(navigation: noopNavigation(openSmartG: { onClose in closeSmartG = onClose }))
        sut.loadThemes()
        sut.openSmartG()

        repository.add(name: "#travel", content: "#sea", image: nil, thumbnail: nil)
        closeSmartG()

        #expect(sut.themeCount == 1)
    }

    @Test func applyOrder_persistsTheNewOrder() {
        let (sut, repository) = makeSUT()
        seedThemes(["A", "B", "C"], in: repository)
        sut.loadThemes()
        let ids = sut.themeIDs

        sut.applyOrder([ids[1], ids[2], ids[0]])

        #expect(names(sut) == ["B", "C", "A"])
        #expect(repository.fetchAll().compactMap(\.name) == ["B", "C", "A"])
    }

    @Test func applyOrder_ignoresAnOrderMissingThemes() {
        let (sut, repository) = makeSUT()
        seedThemes(["A", "B"], in: repository)
        sut.loadThemes()

        sut.applyOrder([sut.themeIDs[1]])

        #expect(names(sut) == ["A", "B"])
    }

    @Test func themeRow_countsTheHashtagsOfTheTheme() {
        let (sut, repository) = makeSUT()
        repository.add(name: "One", content: "#travel", image: nil, thumbnail: nil)
        repository.add(name: "Two", content: "#travel #sea", image: nil, thumbnail: nil)
        sut.loadThemes()

        #expect(sut.themeRow(at: 0)?.hashtagCountText == "1 hashtag")
        #expect(sut.themeRow(at: 1)?.hashtagCountText == "2 hashtags")
    }

    @Test func deleteTheme_removesItFromRepository() {
        let (sut, repository) = makeSUT()
        seedThemes(["A", "B"], in: repository)
        sut.loadThemes()

        sut.deleteTheme(at: 0)

        #expect(names(sut) == ["B"])
        #expect(repository.fetchAll().count == 1)
    }

    @Test func deleteTheme_withInvalidIndex_doesNothing() {
        let (sut, _) = makeSUT()
        sut.deleteTheme(at: 5)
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
    ) -> (PackListViewModel, FakeSettings) {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let theme = repository.add(name: nil, content: content, image: nil, thumbnail: nil)
        let settings = FakeSettings()
        let viewModel = PackListViewModel(
            theme: theme,
            repository: repository,
            settings: settings,
            clipboard: clipboard,
            navigation: navigation)
        return (viewModel, settings)
    }

    @Test func copyPack_putsThatPackOnTheClipboard() {
        let clipboard = FakeClipboard()
        let (sut, _) = makeSUT(clipboard: clipboard)
        sut.loadPacks()

        sut.copyPack(at: 1)

        #expect(clipboard.string == sut.packs[1])
    }

    @Test func editTheme_asksTheCoordinatorAndReportsWhenTheEditorCloses() {
        var requestedPack: String?
        var closedAfterSave: Bool?
        let (sut, _) = makeSUT(navigation: PackListNavigation(editTheme: { _, pack, onClose in
            requestedPack = pack
            onClose(true)
        }))

        sut.editTheme(highlighting: "#a #b") { saved in closedAfterSave = saved }

        #expect(requestedPack == "#a #b")
        #expect(closedAfterSave == true)
    }

    @Test func loadPacks_afterTheEditorSaved_showsTheStoredContentAndEditsIt() {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let opened = repository.add(name: "Travel", content: "#a #b", image: nil, thumbnail: nil)
        var themeSentToTheEditor: Theme?
        let sut = PackListViewModel(
            theme: opened,
            repository: repository,
            settings: FakeSettings(),
            clipboard: FakeClipboard(),
            navigation: PackListNavigation(editTheme: { theme, _, _ in themeSentToTheEditor = theme }))
        var saved = opened
        saved.content = "#a #b #sun"
        repository.update(saved)

        sut.loadPacks()
        sut.editTheme(highlighting: nil) { _ in }

        #expect(sut.packs == ["#a #b", "#sun"])
        #expect(themeSentToTheEditor?.content == "#a #b #sun")
    }

    @Test func copyPack_ignoresAnIndexOutsideThePacks() {
        let clipboard = FakeClipboard()
        let (sut, _) = makeSUT(clipboard: clipboard)
        sut.loadPacks()

        sut.copyPack(at: 9)

        #expect(clipboard.string == nil)
    }

    @Test func loadPacks_chunksContentByTagsPerPack() {
        let (sut, _) = makeSUT()
        sut.loadPacks()
        #expect(sut.packs == ["#a #b", "#c"])
    }

    @Test func packRow_exposesFirstTagAndCountPerPack() {
        let (sut, _) = makeSUT()
        sut.loadPacks()

        #expect(sut.packRow(at: 0)?.firstTag == "#a")
        #expect(sut.packRow(at: 0)?.count == String(format: "%d hashtags".localized(), 2))
        #expect(sut.packRow(at: 1)?.firstTag == "#c")
        #expect(sut.packRow(at: 1)?.count == "1 hashtag".localized())
    }

    @Test func packRow_previewsTheHashtagsThatFollowTheFirst() {
        let (sut, settings) = makeSUT(content: "#a #b #c #d #e #f #g #h")
        settings.tagsPerPack = 7
        sut.loadPacks()

        #expect(sut.packRow(at: 0)?.nextTags == "#b #c #d #e #f")
        #expect(sut.packRow(at: 1)?.nextTags == "")
    }

    @Test func packRow_withStaleIndex_isNil() {
        let (sut, _) = makeSUT()
        sut.loadPacks()
        #expect(sut.packRow(at: 9) == nil)
    }

    @Test func packRow_whenThePackIsEmpty_saysItHasNoHashtags() {
        let (sut, _) = makeSUT(content: "")
        sut.loadPacks()
        #expect(sut.packRow(at: 0)?.firstTag == nil)
        #expect(sut.packRow(at: 0)?.count == "0 hashtags".localized())
    }

    @Test func postCopyAction_respectsKeepPacksOrderAndRedirectSettings() {
        let (sut, settings) = makeSUT()
        settings.keepPacksOrder = true
        settings.openInstagramAfterCopy = true
        settings.instagramUsername = "packtags"

        let action = sut.postCopyAction()

        #expect(action.shouldMovePackToBottom == false)
        #expect(action.instagramAppURL == "instagram://user?username=packtags")
        #expect(action.instagramWebURL == "https://instagram.com/packtags")
    }

    @Test func postCopyAction_withRedirectOff_hasNoLinks() {
        let (sut, settings) = makeSUT()
        settings.openInstagramAfterCopy = false

        #expect(sut.postCopyAction().instagramAppURL == nil)
        #expect(sut.postCopyAction().shouldMovePackToBottom == true)
    }

    @Test func toggleInstagramRedirect_withoutUsername_promptsForIt() {
        let (sut, _) = makeSUT()
        guard case .promptForUsername = sut.toggleInstagramRedirect() else {
            Issue.record("expected promptForUsername")
            return
        }
    }

    @Test func toggleInstagramRedirect_flipsTheSettingBothWays() {
        let (sut, settings) = makeSUT()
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

    @Test func saveInstagramUsername_trimsAndEnablesRedirect() {
        let (sut, settings) = makeSUT()

        let saved = sut.saveInstagramUsername("  packtags \n")

        #expect(saved == "packtags")
        #expect(settings.instagramUsername == "packtags")
        #expect(settings.openInstagramAfterCopy)
    }

    @Test func deletePack_removesThatPackAndKeepsTheOthersStored() {
        let (sut, _) = makeSUT(content: "#a #b #c #d #e")
        sut.loadPacks()

        sut.deletePack(at: 1)
        sut.loadPacks()

        #expect(sut.packs == ["#a #b", "#e"])
    }

    @Test func moveCopiedPackToBottom_movesTheCopiedPackEvenAfterAnEarlierPackWasDeleted() {
        let (sut, _) = makeSUT(content: "#a #b #c #d #e #f")
        sut.loadPacks()
        sut.copyPack(at: 1)

        sut.deletePack(at: 0)
        sut.moveCopiedPackToBottom()
        sut.loadPacks()

        #expect(sut.packs == ["#e #f", "#c #d"])
    }

    @Test func moveCopiedPackToBottom_whenTheCopiedPackWasDeleted_movesNothing() {
        let (sut, _) = makeSUT(content: "#a #b #c #d #e #f")
        sut.loadPacks()
        sut.copyPack(at: 1)

        sut.deletePack(at: 1)
        sut.moveCopiedPackToBottom()
        sut.loadPacks()

        #expect(sut.packs == ["#a #b", "#e #f"])
    }

    @Test func deletePack_ignoresAnIndexOutsideThePacks() {
        let (sut, _) = makeSUT()
        sut.loadPacks()

        sut.deletePack(at: 9)

        #expect(sut.packs == ["#a #b", "#c"])
    }

    @Test func instagramUsername_isEmptyUntilSaved_thenGivesTheSavedAccount() {
        let (sut, _) = makeSUT()
        #expect(sut.instagramUsername == "")

        _ = sut.saveInstagramUsername("packtags")

        #expect(sut.instagramUsername == "packtags")
    }
}

// MARK: - SettingsKey contract

@Suite struct SettingsKeyContractTests {

    @Test func rawValues_matchTheShippedOnDiskContract() {
        #expect(SettingsKey.hasSeenOnboarding == "isNewUser")
        #expect(SettingsKey.tipsAlertShown == "showTipsAlertShown")
        #expect(SettingsKey.instagramUsername == "Instagram Username")
        #expect(SettingsKey.openInstagramAfterCopy == "goInsta")
        #expect(SettingsKey.keepPacksOrder == "Keep Packs Order")
        #expect(SettingsKey.saveAndShuffle == "Save & Shuffle")
        #expect(SettingsKey.setupInfoShown == "setupInfoShown")
        #expect(SettingsKey.pressedFacebookLoginButton == "pressedFBLoginButton")
        #expect(SettingsKey.quantityOfTagsPerPack == "QuantityOfTagsPerPack")
        #expect(SettingsKey.timesLaunched == "numberOfTimesLaunched")
        #expect(SettingsKey.lastVersionPromptedForReview == "lastVersion")
    }

    @Test func seedTrigger_onlyFiresWhenOnboardingWasNeverSeen() {
        let defaults = UserDefaults(suiteName: "SettingsKeyContractTests")!
        defaults.removePersistentDomain(forName: "SettingsKeyContractTests")
        let settings = UserDefaultsAppSettings(defaults: defaults)

        #expect(settings.hasSeenOnboarding == false)

        defaults.set(true, forKey: "isNewUser")
        #expect(settings.hasSeenOnboarding == true)
    }
}

// MARK: - Settings catalog (built by SettingsViewModel)

@Suite @MainActor struct SettingsCatalogTests {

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

    private func makeSUT() -> SettingsViewModel {
        SettingsViewModel(
            settings: FakeSettings(),
            navigation: SettingsNavigation(
                openQuantityPicker: {},
                replayOnboarding: {},
                openFacebookSetup: {},
                openSetupInfo: {}))
    }

    @Test func catalog_hasFiveSections() {
        #expect(makeSUT().sections.count == 5)
    }

    @Test func firstAccountRow_emitsEditInstagram() {
        let sut = makeSUT()
        var event: SettingsViewModel.ViewEvent?
        sut.onViewEvent = { event = $0 }

        guard case .staticCell(let option) = sut.sections[0].options[0] else {
            Issue.record("expected a static cell")
            return
        }
        option.handler()

        guard case .editInstagram = event else {
            Issue.record("expected an editInstagram event")
            return
        }
    }

    @Test func switchRow_keepsItsNewStateWhenShownAgain() {
        let sut = makeSUT()
        guard case .switchCell(let option) = sut.sections[1].options[1] else {
            Issue.record("expected a switch cell")
            return
        }
        option.onToggle(true)

        guard case .switchCell(let shownAgain) = sut.sections[1].options[1] else { return }
        #expect(shownAgain.isOn)
    }

    @Test func legalSection_opensAWebPagePerRow() {
        let sut = makeSUT()
        var openedCount = 0
        sut.onViewEvent = { if case .openWebPage = $0 { openedCount += 1 } }

        for option in sut.sections[4].options {
            if case .staticCell(let model) = option { model.handler() }
        }

        #expect(openedCount == 3)
    }
}

// MARK: - SettingsViewModel

@Suite @MainActor struct SettingsViewModelTests {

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

    private func navigation(openQuantityPicker: @escaping () -> Void = {}) -> SettingsNavigation {
        SettingsNavigation(
            openQuantityPicker: openQuantityPicker,
            replayOnboarding: {},
            openFacebookSetup: {},
            openSetupInfo: {})
    }

    private func staticHandler(_ vm: SettingsViewModel, section: Int, row: Int) -> (() -> Void)? {
        guard case .staticCell(let model) = vm.sections[section].options[row] else { return nil }
        return model.handler
    }

    @Test func quantityRow_routesThroughNavigation() {
        var fired = false
        let vm = SettingsViewModel(settings: FakeSettings(), navigation: navigation(openQuantityPicker: { fired = true }))

        staticHandler(vm, section: 1, row: 0)?()

        #expect(fired)
    }

    @Test func shareRow_emitsShareAppEvent() {
        let vm = SettingsViewModel(settings: FakeSettings(), navigation: navigation())
        var event: SettingsViewModel.ViewEvent?
        vm.onViewEvent = { event = $0 }

        staticHandler(vm, section: 3, row: 1)?()

        if case .shareApp = event {} else {
            Issue.record("expected a shareApp event, got \(String(describing: event))")
        }
    }

    @Test func saveInstagramUsername_trimsWhitespace() {
        let settings = FakeSettings()
        let vm = SettingsViewModel(settings: settings, navigation: navigation())

        vm.saveInstagramUsername("  packtags  ")

        #expect(settings.instagramUsername == "packtags")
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

    @Test func save_createsANewThemeWithSanitizedContent() {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let sut = ThemeEditorViewModel(theme: nil, repository: repository, settings: FakeSettings(), navigation: .ignored)
        sut.themeTitle = "Travel"

        sut.save(rawText: "#sea #sea and some #sun", imageData: nil, thumbnailData: nil)

        #expect(repository.fetchAll().count == 1)
        #expect(sut.theme?.name == "Travel")
        #expect(sut.theme?.content == "#sea #sun")
    }

    @Test func spokenEditorName_startsWithTheThemeOnceItHasAName() {
        let sut = makeSUT()
        #expect(sut.spokenEditorName == "Hashtags".localized())

        sut.themeTitle = "Travel"
        #expect(sut.spokenEditorName == "Travel, \("Hashtags".localized())")
    }

    @Test func spokenHighlight_namesThePackByItsFirstHashtag() {
        let sut = makeSUT()
        #expect(sut.spokenHighlight(of: "#sea #sun") == String(format: "The pack %@ is highlighted".localized(), "#sea"))
        #expect(sut.spokenHighlight(of: "") == nil)
    }

    @Test func nameAlert_withoutATitle_promptsForAName() {
        let sut = makeSUT()

        let alert = sut.nameAlert

        #expect(alert.title == "New Theme".localized())
        #expect(alert.message.isEmpty)
        #expect(alert.placeholder == "Enter Name".localized())
    }

    @Test func nameAlert_withATitle_promptsForARename() {
        let sut = makeSUT()
        sut.themeTitle = "Travel"

        let alert = sut.nameAlert

        #expect(alert.title == "Travel")
        #expect(alert.message == "Edit Name".localized())
        #expect(alert.placeholder == "Enter New Name".localized())
    }

    @Test func contentByPrepending_intoAnEmptyEditor_isTheRecognizedTextAlone() {
        #expect(makeSUT().contentByPrepending(recognizedText: "#sun", to: "") == "#sun")
    }

    @Test func contentByPrepending_ontoExistingText_separatesWithABlankLine() {
        #expect(makeSUT().contentByPrepending(recognizedText: "#sun", to: "#sea") == "#sun\n\n#sea")
    }

    @Test func save_updatesAnExistingTheme_withoutCreatingANewOne() {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let existing = repository.add(name: "Old", content: "#old", image: nil, thumbnail: nil)

        let sut = ThemeEditorViewModel(theme: existing, repository: repository, settings: FakeSettings(), navigation: .ignored)
        sut.themeTitle = "Updated"
        sut.save(rawText: "#new #new", imageData: nil, thumbnailData: nil)

        #expect(repository.fetchAll().count == 1)
        #expect(sut.theme?.name == "Updated")
        #expect(sut.theme?.content == "#new")
    }

    @Test func save_storesImageAndThumbnailData() {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let sut = ThemeEditorViewModel(theme: nil, repository: repository, settings: FakeSettings(), navigation: .ignored)
        sut.themeTitle = "Travel"
        let image = Data([0x01, 0x02])
        let thumbnail = Data([0x03])

        sut.save(rawText: "#sea", imageData: image, thumbnailData: thumbnail)

        #expect(sut.theme?.image == image)
        #expect(sut.theme?.thumbnail == thumbnail)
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

    @Test func contentForDisplay_groupsTheContentIntoPacks() {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let theme = repository.add(name: nil, content: "#a #b #c #d", image: nil, thumbnail: nil)
        let settings = FakeSettings()
        settings.tagsPerPack = 2
        let sut = ThemeEditorViewModel(theme: theme, repository: repository, settings: settings, navigation: .ignored)

        #expect(sut.contentForDisplay() == "#a #b\n\n#c #d")
    }
}

// MARK: - CoreDataHashtagRepository

@MainActor
@Suite struct CoreDataHashtagRepositoryTests {
    private let day: TimeInterval = 86_400

    private func makeContext() -> NSManagedObjectContext {
        PersistenceController(modelName: "SmartTags", inMemory: true).viewContext
    }

    private func savedTitles(in context: NSManagedObjectContext) throws -> [String] {
        try context.fetch(NSFetchRequest<HashtagEntity>(entityName: "Hashtag")).compactMap(\.title).sorted()
    }

    @Test func recordSearch_replacesAnEarlierSearchOfTheSameHashtag() throws {
        let context = makeContext()
        let repository = CoreDataHashtagRepository(context: context)

        repository.recordSearch("#sea")
        repository.recordSearch("#sea")

        #expect(try savedTitles(in: context) == ["#sea"])
    }

    @Test func savedHashtags_returnsEachStoredSearchWithItsDate() {
        let searchDate = Date(timeIntervalSince1970: 1_000_000)
        let repository = CoreDataHashtagRepository(context: makeContext(), now: { searchDate })

        repository.recordSearch("#sea")

        #expect(repository.savedHashtags() == [SavedHashtag(title: "#sea", searchDate: searchDate)])
    }

    @Test func recordSearch_dropsHashtagsThatLeftTheSevenDayWindow() throws {
        let context = makeContext()
        let start = Date(timeIntervalSince1970: 1_000_000)
        var now = start
        let repository = CoreDataHashtagRepository(context: context, now: { now })

        repository.recordSearch("#old")
        now = start + 3 * day
        repository.recordSearch("#recent")
        now = start + 8 * day
        repository.recordSearch("#new")

        #expect(try savedTitles(in: context) == ["#new", "#recent"])
    }
}

extension ThemeEditorNavigation {
    static var ignored: ThemeEditorNavigation { ThemeEditorNavigation(didSave: {}, didCancel: {}) }
}

@Suite struct OnboardingViewModelTests {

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

    @Test func markAsSeen_recordsThatOnboardingWasSeen() {
        let settings = FakeSettings()
        let sut = OnboardingViewModel(appSettings: settings, navigation: OnboardingNavigation(didFinish: {}))

        sut.markAsSeen()

        #expect(settings.hasSeenOnboarding)
    }

    @Test func didDismiss_tellsTheCoordinatorOnboardingFinished() {
        var finished = false
        let sut = OnboardingViewModel(
            appSettings: FakeSettings(), navigation: OnboardingNavigation(didFinish: { finished = true }))

        sut.didDismiss()

        #expect(finished)
    }
}

@Suite struct QuantityPickerViewModelTests {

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

    @Test func listsQuantitiesFromThirtyDownToFive() {
        let sut = QuantityPickerViewModel(appSettings: FakeSettings())

        #expect(sut.quantityCount == 26)
        #expect(sut.title(at: 0) == "30")
        #expect(sut.title(at: 25) == "5")
    }

    @Test func selectedIndex_pointsAtTheSavedQuantity() {
        let settings = FakeSettings()
        settings.tagsPerPack = 10
        let sut = QuantityPickerViewModel(appSettings: settings)

        #expect(sut.title(at: sut.selectedIndex) == "10")
    }

    @Test func select_savesTheChosenQuantity() {
        let settings = FakeSettings()
        let sut = QuantityPickerViewModel(appSettings: settings)

        sut.select(at: 20)

        #expect(settings.tagsPerPack == 10)
    }
}
