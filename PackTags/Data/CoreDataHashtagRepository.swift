import CoreData

/// Core Data implementation over the dedicated SmartTags store.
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

        if let existing = stored.first(where: { $0.title == hashtag }) {
            context.delete(existing)
        }
        pruneExpired(in: stored, now: searchDate)

        let entry = HashtagEntity(context: context)
        entry.id = UUID()
        entry.title = hashtag
        entry.addDate = searchDate

        do {
            try context.save()
        } catch {
            // Revert the failed insert/deletes so they don't linger as dirty state and
            // poison the next save. The SmartTags context is used only by this flow.
            context.rollback()
            AppLogger.persistence.error(
                "Saving a searched hashtag failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func savedHashtags() -> [SavedHashtag] {
        fetchAll().compactMap { entry in
            guard let title = entry.title, let searchDate = entry.addDate else { return nil }
            return SavedHashtag(title: title, searchDate: searchDate)
        }
    }

    private func pruneExpired(in stored: [HashtagEntity], now: Date) {
        let cutoff = SavedHashtagWindow.cutoff(now: now)
        for hashtag in stored where (hashtag.addDate ?? now) <= cutoff {
            context.delete(hashtag)
        }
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
