import CoreData

final class CoreDataHashtagRepository: HashtagRepositoryProtocol {
    private let context: NSManagedObjectContext
    private let now: () -> Date

    init(context: NSManagedObjectContext, now: @escaping () -> Date = Date.init) {
        self.context = context
        self.now = now
    }

    func recordSearch(_ hashtag: String) {
        let searchDate = now()
        let stored = fetchAll()

        for earlierSearch in stored where SavedHashtag.isSameSearch(earlierSearch.title ?? "", as: hashtag) {
            context.delete(earlierSearch)
        }
        deleteHashtagsOutsideTheWindow(in: stored, now: searchDate)

        let entry = HashtagEntity(context: context)
        entry.id = UUID()
        entry.title = hashtag
        entry.addDate = searchDate

        do {
            try context.saveInLoadedStore()
        } catch {
            discardUnsavedChanges(afterSaveError: error)
        }
    }

    func savedHashtags() -> [SavedHashtag] {
        fetchAll().compactMap { entry in
            guard let title = entry.title, let searchDate = entry.addDate else { return nil }
            return SavedHashtag(title: title, searchDate: searchDate)
        }
    }

    private func deleteHashtagsOutsideTheWindow(in stored: [HashtagEntity], now: Date) {
        let windowStart = SavedHashtagWindow.windowStart(now: now)
        for hashtag in stored where (hashtag.addDate ?? now) <= windowStart {
            context.delete(hashtag)
        }
    }

    private func discardUnsavedChanges(afterSaveError error: Error) {
        context.rollback()
        AppLogger.persistence.error(
            "Saving a searched hashtag failed: \(error.localizedDescription, privacy: .public)")
    }

    private func fetchAll() -> [HashtagEntity] {
        let request = NSFetchRequest<HashtagEntity>(entityName: "Hashtag")

        do {
            return try context.fetch(request)
        } catch {
            AppLogger.persistence.error(
                "Failed to fetch saved hashtags: \(error.localizedDescription, privacy: .private)")
            return []
        }
    }
}
