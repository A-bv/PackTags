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

    private func withStoreFile(_ content: Data? = nil, _ body: (URL) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Store.sqlite")
        try content?.write(to: url)
        try body(url)
    }

    @Test func theReadyMadeThemes_openWithTheirCoversAndNoHashtagTwice() throws {
        let readyMade = try #require(Bundle.main.resourceURL?.appendingPathComponent("SeedData"))
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.copyItem(at: readyMade, to: copy)
        defer { try? FileManager.default.removeItem(at: copy) }

        let persistence = PersistenceController(storeURL: copy.appendingPathComponent("PackTags.sqlite"))
        let repo = CoreDataThemeRepository(context: persistence.viewContext)
        let themes = repo.fetchAll()

        #expect(themes.count == 11)
        for theme in themes {
            let hashtags = (theme.content ?? "").lowercased().split(separator: " ")
            #expect(hashtags.count >= 180, "\(theme.name ?? "")")
            #expect(Set(hashtags).count == hashtags.count, "\(theme.name ?? "")")
            #expect(repo.coverImage(of: theme).flatMap(UIImage.init(data:)) != nil, "\(theme.name ?? "")")
        }
    }

    private let unreadableStore = Data(repeating: 0x41, count: 8192)

    @Test func resetStore_wipesTheDataAndCanSaveAgainAtOnce() throws {
        try withStoreFile { url in
            let persistence = PersistenceController(storeURL: url)
            let repo = CoreDataThemeRepository(context: persistence.viewContext)
            try repo.add(name: "Doomed", content: nil, image: nil, thumbnail: nil)

            persistence.resetStore()
            #expect(repo.fetchAll().isEmpty)

            try repo.add(name: "New", content: nil, image: nil, thumbnail: nil)
            let reopened = PersistenceController(storeURL: url)
            #expect(CoreDataThemeRepository(context: reopened.viewContext).fetchAll().map(\.name) == ["New"])
        }
    }

    @Test func anUnreadableStore_isKeptUntilItIsReset_thenSavesWithoutARelaunch() throws {
        try withStoreFile(unreadableStore) { url in
            let persistence = PersistenceController(storeURL: url)
            #expect(persistence.loadError != nil)
            #expect(try Data(contentsOf: url) == unreadableStore)

            persistence.resetStore()
            #expect(persistence.loadError == nil)

            let repo = CoreDataThemeRepository(context: persistence.viewContext)
            try repo.add(name: "New", content: nil, image: nil, thumbnail: nil)
            #expect(repo.fetchAll().map(\.name) == ["New"])
        }
    }

    @Test func anUnreadableStore_isRebuiltOnItsOwn_whenAsked() throws {
        try withStoreFile(unreadableStore) { url in
            let persistence = PersistenceController(modelName: "SmartTags", storeURL: url, rebuildsAnUnreadableStore: true)
            #expect(persistence.loadError == nil)

            let repo = CoreDataHashtagRepository(context: persistence.viewContext)
            repo.recordSearch("sea")
            #expect(repo.savedHashtags().map(\.title) == ["sea"])
        }
    }

    @Test func savingWithoutALoadedStore_failsWithoutCrashing() throws {
        try withStoreFile(unreadableStore) { url in
            let persistence = PersistenceController(storeURL: url)
            let repo = CoreDataThemeRepository(context: persistence.viewContext)

            #expect(throws: NSManagedObjectContext.NoStoreLoaded.self) {
                try repo.add(name: "Lost", content: nil, image: nil, thumbnail: nil)
            }
            #expect(repo.fetchAll().isEmpty)
        }
    }

    @Test func add_thenFetchAll_returnsTheStoredTheme() throws {
        let sut = makeSUT()

        try sut.add(name: "Travel", content: "#travel #sunset", image: nil, thumbnail: nil)

        let fetched = sut.fetchAll()
        #expect(fetched.count == 1)
        #expect(fetched.first?.name == "Travel")
    }

    @Test func fetchAll_sortsByOrderIndex() throws {
        let sut = makeSUT()

        let first = try sut.add(name: "A", content: nil, image: nil, thumbnail: nil)
        let second = try sut.add(name: "B", content: nil, image: nil, thumbnail: nil)
        try sut.reorder([second, first])

        #expect(sut.fetchAll().compactMap(\.name) == ["B", "A"])
    }

    @Test func delete_removesThemeFromStore() throws {
        let sut = makeSUT()
        let theme = try sut.add(name: "Doomed", content: nil, image: nil, thumbnail: nil)

        try sut.delete(theme)

        #expect(sut.fetchAll().isEmpty)
    }

    @Test func add_appendsEachThemeToTheStore() throws {
        let sut = makeSUT()
        #expect(sut.fetchAll().isEmpty)

        try sut.add(name: "One", content: nil, image: nil, thumbnail: nil)
        try sut.add(name: "Two", content: nil, image: nil, thumbnail: nil)

        #expect(sut.fetchAll().compactMap(\.name) == ["One", "Two"])
    }

    @Test func update_changesTheCoverOnlyWhenGivenANewOne() throws {
        let sut = makeSUT()
        let theme = try sut.add(name: "A", content: nil, image: Data([1]), thumbnail: nil)

        try sut.update(theme)
        #expect(sut.coverImage(of: theme) == Data([1]))

        try sut.update(theme, newCoverImage: Data([2]))
        #expect(sut.coverImage(of: theme) == Data([2]))
    }

    @Test func add_afterADeletion_givesTheNewThemeItsOwnPlaceAtTheEnd() throws {
        let sut = makeSUT()
        let first = try sut.add(name: "A", content: nil, image: nil, thumbnail: nil)
        let second = try sut.add(name: "B", content: nil, image: nil, thumbnail: nil)
        try sut.delete(first)

        let third = try sut.add(name: "C", content: nil, image: nil, thumbnail: nil)

        #expect(third.orderIndex > second.orderIndex)
        #expect(sut.fetchAll().map(\.name) == ["B", "C"])
    }

    @Test func tagsAlreadyStored_returnsOnlyTagsPresentInThemeContent() throws {
        let sut = makeSUT()
        try sut.add(name: nil, content: "#sunset #beach", image: nil, thumbnail: nil)

        let matched = sut.tagsAlreadyStored(tags: ["#sunset", "#mountain"])

        #expect(matched == ["#sunset"])
    }

    @Test func tagsAlreadyStored_withEmptyInput_returnsEmpty() {
        let sut = makeSUT()
        #expect(sut.tagsAlreadyStored(tags: []).isEmpty)
    }
}

// MARK: - Failed saves

final class RefusingContext: NSManagedObjectContext, @unchecked Sendable {
    struct SaveRefused: Error {}

    var refusesToSave = false

    override func save() throws {
        guard !refusesToSave else { throw SaveRefused() }
        try super.save()
    }

    @MainActor
    static func inMemory() -> RefusingContext {
        let context = RefusingContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = PersistenceController(inMemory: true).viewContext.persistentStoreCoordinator
        return context
    }
}

@Suite @MainActor struct FailedThemeSaveTests {
    private let context = RefusingContext.inMemory()

    @Test func add_whenTheSaveFails_leavesNoThemeBehind() throws {
        let sut = CoreDataThemeRepository(context: context)
        context.refusesToSave = true

        #expect(throws: RefusingContext.SaveRefused.self) {
            try sut.add(name: "Lost", content: nil, image: nil, thumbnail: nil)
        }

        #expect(sut.fetchAll().isEmpty)
    }

    @Test func update_whenTheSaveFails_restoresTheStoredTheme() throws {
        let sut = CoreDataThemeRepository(context: context)
        var theme = try sut.add(name: "Travel", content: "#sea", image: nil, thumbnail: nil)
        context.refusesToSave = true
        theme.content = "#sun"

        #expect(throws: RefusingContext.SaveRefused.self) { try sut.update(theme) }

        #expect(sut.theme(withID: theme.id)?.content == "#sea")
    }

    @Test func aFailedSave_doesNotBlockTheNextOne() throws {
        let sut = CoreDataThemeRepository(context: context)
        context.refusesToSave = true
        _ = try? sut.add(name: "Lost", content: nil, image: nil, thumbnail: nil)
        context.refusesToSave = false

        try sut.add(name: "Kept", content: nil, image: nil, thumbnail: nil)

        #expect(sut.fetchAll().map(\.name) == ["Kept"])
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

    @Test func recordSearch_countsTheSameHashtagOnce_howeverItIsTyped() throws {
        let context = makeContext()
        let repository = CoreDataHashtagRepository(context: context)

        repository.recordSearch("#sea")
        repository.recordSearch("sea")
        repository.recordSearch("#Sea")

        #expect(try savedTitles(in: context) == ["#Sea"])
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
