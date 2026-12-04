@preconcurrency import CoreData
import os

private let modelCache = OSAllocatedUnfairLock(initialState: [String: NSManagedObjectModel]())

private func sharedModel(named name: String) -> NSManagedObjectModel? {
    modelCache.withLock { cache in
        if let cached = cache[name] { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else { return nil }
        cache[name] = model
        return model
    }
}

final class PersistenceController {
    private let container: NSPersistentContainer

    var viewContext: NSManagedObjectContext { container.viewContext }

    private(set) var loadError: Error?

    init(modelName: String = "PackTags", inMemory: Bool = false, storeURL: URL? = nil) {
        if let model = sharedModel(named: modelName) {
            container = NSPersistentContainer(name: modelName, managedObjectModel: model)
        } else {
            container = NSPersistentContainer(name: modelName)
        }

        if let description = container.persistentStoreDescriptions.first {
            if inMemory {
                description.url = URL(fileURLWithPath: "/dev/null")
            } else if let storeURL {
                description.url = storeURL
            }
        }

        var encounteredError: Error?
        container.loadPersistentStores { _, error in
            encounteredError = error
        }
        loadError = encounteredError

        if let encounteredError {
            AppLogger.persistence.fault("Failed to load persistent store '\(modelName, privacy: .public)': \(encounteredError.localizedDescription, privacy: .private)")
        }
    }

    func destroyStore() {
        guard let url = container.persistentStoreDescriptions.first?.url else { return }
        do {
            try container.persistentStoreCoordinator.destroyPersistentStore(at: url, type: .sqlite)
        } catch {
            AppLogger.persistence.error("Failed to destroy store: \(error.localizedDescription, privacy: .private)")
        }
    }

    @discardableResult
    func saveIfNeeded() -> Bool {
        let context = container.viewContext
        guard context.hasChanges else { return true }

        do {
            try context.save()
            return true
        } catch {
            AppLogger.persistence.error("Failed to save view context: \(error.localizedDescription, privacy: .private)")
            return false
        }
    }
}
