import Foundation

extension AppDelegate {
    func seedData() {
        let fileManager = FileManager.default

        guard let seedFolderURL = Bundle.main.resourceURL?.appendingPathComponent("SeedData"),
              let applicationSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            AppLogger.lifecycle.error("Seed data source or destination unavailable.")
            return
        }

        let storeURL = applicationSupportURL.appendingPathComponent("PackTags.sqlite")
        guard !fileManager.fileExists(atPath: storeURL.path) else { return }

        do {
            try fileManager.createDirectory(at: applicationSupportURL, withIntermediateDirectories: true)

            for seedFile in try fileManager.contentsOfDirectory(at: seedFolderURL, includingPropertiesForKeys: nil) {
                try fileManager.copyItem(at: seedFile, to: applicationSupportURL.appendingPathComponent(seedFile.lastPathComponent))
            }
        } catch {
            AppLogger.lifecycle.error("Failed to seed sample data: \(error.localizedDescription, privacy: .private)")
        }
    }
}
