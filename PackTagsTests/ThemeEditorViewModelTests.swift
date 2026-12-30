import CoreData
import TapTagKit
import Testing
import UIKit
@testable import PackTags

@Suite @MainActor struct ThemeEditorViewModelTests {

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
