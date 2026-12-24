import Foundation

protocol ThemeRepositoryProtocol {
    func fetchAll() -> [Theme]

    func theme(withID id: ThemeID) -> Theme?

    func coverImage(of theme: Theme) -> Data?

    @discardableResult
    func add(name: String?, content: String?, image: Data?, thumbnail: Data?) throws -> Theme

    func update(_ theme: Theme, newCoverImage: Data?) throws

    func delete(_ theme: Theme) throws

    func reorder(_ orderedThemes: [Theme]) throws

    func tagsAlreadyStored(tags: [String]) -> [String]
}

extension ThemeRepositoryProtocol {
    func update(_ theme: Theme) throws {
        try update(theme, newCoverImage: nil)
    }
}
