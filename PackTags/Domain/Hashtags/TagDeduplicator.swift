import Foundation

struct TagDeduplicator {
    private let repository: any ThemeRepositoryProtocol

    init(repository: any ThemeRepositoryProtocol) {
        self.repository = repository
    }

    func sanitize(rawText: String, currentThemeContent: String?, shuffle: Bool) -> String {
        var cleanTags = deduplicated(HashtagParser.parse(rawText))

        if !cleanTags.isEmpty {
            let alreadyStored = Set(tagsAlreadyStored(among: cleanTags, excluding: currentThemeContent))
            cleanTags = cleanTags.filter { !alreadyStored.contains($0) }
        }

        if shuffle {
            cleanTags = cleanTags.shuffled()
        }

        return cleanTags.joined(separator: " ")
    }

    private func tagsAlreadyStored(among tags: [String], excluding currentThemeContent: String?) -> [String] {
        let currentTags = HashtagParser.comparableTags(in: currentThemeContent)
        return repository.tagsAlreadyStored(tags: tags.filter { !currentTags.contains(HashtagParser.comparable($0)) })
    }

    private func deduplicated(_ tags: [String]) -> [String] {
        var seen = Set<String>()
        return tags.filter { seen.insert(HashtagParser.comparable($0)).inserted }
    }
}
