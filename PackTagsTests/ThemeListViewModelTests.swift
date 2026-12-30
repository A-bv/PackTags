import Testing
import UIKit
@testable import PackTags

@Suite @MainActor struct ThemeListViewModelTests {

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
                settings: FakeSettings(tagsPerPack: 30),
                navigation: navigation ?? noopNavigation()),
            repository)
    }

    private func makeSUTWithSettings() -> (ThemeListViewModel, FakeSettings) {
        let repository = CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)
        let settings = FakeSettings(tagsPerPack: 30)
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
        let sut = ThemeListViewModel(repository: repository, settings: FakeSettings(tagsPerPack: 30), navigation: noopNavigation())
        sut.loadThemes()
        context.refusesToSave = true

        #expect(throws: RefusingContext.SaveRefused.self) { try sut.deleteTheme(at: 0) }

        #expect(names(sut) == ["A", "B"])
    }

    @Test func applyOrder_whenTheSaveFails_keepsTheFormerOrder() throws {
        let context = RefusingContext.inMemory()
        let repository = CoreDataThemeRepository(context: context)
        try seedThemes(["A", "B"], in: repository)
        let sut = ThemeListViewModel(repository: repository, settings: FakeSettings(tagsPerPack: 30), navigation: noopNavigation())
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
