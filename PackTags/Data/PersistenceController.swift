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

    init(
        modelName: String = "PackTags",
        inMemory: Bool = false,
        storeURL: URL? = nil,
        rebuildsAnUnreadableStore: Bool = false
    ) {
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

        loadStore()
        if rebuildsAnUnreadableStore, loadError != nil { resetStore() }
    }

    func resetStore() {
        let coordinator = container.persistentStoreCoordinator
        guard let url = container.persistentStoreDescriptions.first?.url else { return }
        do {
            try coordinator.persistentStores.forEach(coordinator.remove)
            try coordinator.destroyPersistentStore(at: url, type: .sqlite)
        } catch {
            AppLogger.persistence.error("Failed to destroy store: \(error.localizedDescription, privacy: .private)")
        }
        viewContext.reset()
        loadStore()
    }

    private func loadStore() {
        loadError = nil
        container.loadPersistentStores { [self] _, error in loadError = error }
        if let loadError {
            AppLogger.persistence.fault("Failed to load persistent store '\(self.container.name, privacy: .public)': \(loadError.localizedDescription, privacy: .private)")
        }
    }

    @discardableResult
    func saveIfNeeded() -> Bool {
        let context = container.viewContext
        guard context.hasChanges else { return true }

        do {
            try context.saveInLoadedStore()
            return true
        } catch {
            AppLogger.persistence.error("Failed to save view context: \(error.localizedDescription, privacy: .private)")
            return false
        }
    }
}

extension NSManagedObjectContext {
    struct NoStoreLoaded: Error {}

    func saveInLoadedStore() throws {
        guard persistentStoreCoordinator?.persistentStores.isEmpty == false else { throw NoStoreLoaded() }
        try save()
    }
}
