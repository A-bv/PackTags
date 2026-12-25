import CoreData

final class CoreDataThemeRepository: ThemeRepositoryProtocol {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func fetchAll() -> [Theme] {
        let request = NSFetchRequest<ThemeEntity>(entityName: "ThemeCD")
        request.sortDescriptors = [NSSortDescriptor(key: "orderIndex", ascending: true)]

        do {
            return try context.fetch(request).map(theme(from:))
        } catch {
            AppLogger.persistence.error("Failed to fetch themes: \(error.localizedDescription, privacy: .private)")
            return []
        }
    }

    func theme(withID id: ThemeID) -> Theme? {
        entity(for: id).map(theme(from:))
    }

    func coverImage(of theme: Theme) -> Data? {
        entity(for: theme.id)?.image
    }

    @discardableResult
    func add(name: String?, content: String?, image: Data?, thumbnail: Data?) throws -> Theme {
        let orderIndex = indexAfterTheLastTheme()
        let entity = ThemeEntity(context: context)
        entity.name = name
        entity.content = content
        entity.image = image
        entity.thumbnail = thumbnail
        entity.orderIndex = orderIndex
        try save()
        return theme(from: entity)
    }

    func update(_ theme: Theme, newCoverImage: Data?) throws {
        guard let entity = entity(for: theme.id) else { return }
        entity.name = theme.name
        entity.content = theme.content
        if let newCoverImage { entity.image = newCoverImage }
        entity.thumbnail = theme.thumbnail
        entity.orderIndex = theme.orderIndex
        try save()
    }

    func delete(_ theme: Theme) throws {
        guard let entity = entity(for: theme.id) else { return }
        context.delete(entity)
        try save()
    }

    func reorder(_ orderedThemes: [Theme]) throws {
        for (index, theme) in orderedThemes.enumerated() {
            entity(for: theme.id)?.orderIndex = Int32(index)
        }
        try save()
    }

    func tagsAlreadyStored(tags: [String]) -> [String] {
        guard !tags.isEmpty else { return [] }

        let escaped = tags.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
        let request = NSFetchRequest<ThemeEntity>(entityName: "ThemeCD")
        request.predicate = NSPredicate(format: "content MATCHES %@", ".*(\(escaped))\\b.*")

        do {
            let matchingThemes = try context.fetch(request)
            var matchedTags = Set<String>()
            for theme in matchingThemes {
                guard let content = theme.content else { continue }
                let contentTags = Set(content.components(separatedBy: " "))
                matchedTags.formUnion(contentTags.intersection(tags))
            }
            return Array(matchedTags)
        } catch {
            AppLogger.persistence.error("Failed to match stored tags: \(error.localizedDescription, privacy: .private)")
            return []
        }
    }

    // MARK: - Core Data ↔ domain

    private func theme(from entity: ThemeEntity) -> Theme {
        Theme(
            id: ThemeID(rawValue: entity.objectID.uriRepresentation()),
            name: entity.name,
            content: entity.content,
            thumbnail: entity.thumbnail,
            orderIndex: entity.orderIndex)
    }

    private func entity(for id: ThemeID) -> ThemeEntity? {
        guard let coordinator = context.persistentStoreCoordinator,
              let objectID = coordinator.managedObjectID(forURIRepresentation: id.rawValue) else {
            return nil
        }
        return try? context.existingObject(with: objectID) as? ThemeEntity
    }

    private func indexAfterTheLastTheme() -> Int32 {
        let request = NSFetchRequest<ThemeEntity>(entityName: "ThemeCD")
        request.sortDescriptors = [NSSortDescriptor(key: "orderIndex", ascending: false)]
        request.fetchLimit = 1
        do {
            guard let lastTheme = try context.fetch(request).first else { return 0 }
            return lastTheme.orderIndex + 1
        } catch {
            AppLogger.persistence.error("Failed to find the last theme: \(error.localizedDescription, privacy: .private)")
            return 0
        }
    }

    private func save() throws {
        guard context.hasChanges else { return }

        do {
            try context.saveInLoadedStore()
        } catch {
            context.rollback()
            AppLogger.persistence.error("Failed to save themes: \(error.localizedDescription, privacy: .private)")
            throw error
        }
    }
}
