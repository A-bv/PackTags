import Testing
@testable import PackTags

@MainActor @Suite struct SaveToThemeViewModelTests {
    private let hashtags = ["#sea", "#sun"]

    @Test func save_appendsOnlyTheHashtagsTheThemeLacks() throws {
        let themes = makeThemeRepository()
        let theme = try themes.add(name: "Voyage", content: "#sun #beach", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, to: theme)

        #expect(themes.fetchAll().first?.content == "#sun #beach #sea")
        #expect(sut.confirmation == "Saved in Voyage")
    }

    @Test func save_skipsHashtagsAlreadyStoredInAnotherTheme() throws {
        let themes = makeThemeRepository()
        try themes.add(name: "Mer", content: "#sea", image: nil, thumbnail: nil)
        let target = try themes.add(name: "Ciel", content: "#cloud", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, to: target)

        #expect(themes.fetchAll().first { $0.id == target.id }?.content == "#cloud #sun")
    }

    @Test func save_addsNoCopyOfAHashtagTheThemeHasWithOtherCapitals() throws {
        let themes = makeThemeRepository()
        let target = try themes.add(name: "Mer", content: "#Sea", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, to: target)

        #expect(themes.fetchAll().first?.content == "#Sea #sun")
    }

    @Test func saveInANewTheme_createsNothing_whenEveryHashtagIsAlreadyStored() throws {
        let themes = makeThemeRepository()
        try themes.add(name: "Voyage", content: "#sea #sun", image: nil, thumbnail: nil)
        let sut = SaveToThemeViewModel(repository: themes)

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(themes.fetchAll().count == 1)
        #expect(sut.confirmation == "Already in your themes")
    }

    @Test func saveInANewTheme_whenTheSaveFails_saysSoInsteadOfConfirming() throws {
        let context = RefusingContext.inMemory()
        let sut = SaveToThemeViewModel(repository: CoreDataThemeRepository(context: context))
        context.refusesToSave = true

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(sut.hasFailed)
        #expect(sut.confirmation == "Couldn't save")
        #expect(sut.symbolName == "exclamationmark.circle")
        #expect(sut.themes.isEmpty)
    }

    @Test func savingAgainAfterAFailure_confirmsTheSave() throws {
        let context = RefusingContext.inMemory()
        let sut = SaveToThemeViewModel(repository: CoreDataThemeRepository(context: context))
        context.refusesToSave = true
        sut.save(hashtags, inNewThemeNamed: "#travel")
        context.refusesToSave = false

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(!sut.hasFailed)
        #expect(sut.confirmation == "Saved in #travel")
        #expect(sut.symbolName == "checkmark.circle")
    }

    @Test func savingNothingNewAfterAFailure_noLongerShowsTheFailure() throws {
        let context = RefusingContext.inMemory()
        let themes = CoreDataThemeRepository(context: context)
        let sut = SaveToThemeViewModel(repository: themes)
        context.refusesToSave = true
        sut.save(hashtags, inNewThemeNamed: "#travel")
        context.refusesToSave = false
        try themes.add(name: "Voyage", content: "#sea #sun", image: nil, thumbnail: nil)

        sut.save(hashtags, inNewThemeNamed: "#travel")

        #expect(!sut.hasFailed)
        #expect(sut.confirmation == "Already in your themes")
    }

    @Test func clearConfirmation_hidesTheConfirmation() throws {
        let sut = SaveToThemeViewModel(repository: makeThemeRepository())
        sut.save(hashtags, inNewThemeNamed: "#travel")

        sut.clearConfirmation()

        #expect(sut.confirmation == nil)
    }
}
