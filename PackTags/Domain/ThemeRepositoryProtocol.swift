import Foundation

protocol ThemeRepositoryProtocol {
    func fetchAll() -> [Theme]

    func theme(withID id: ThemeID) -> Theme?

    @discardableResult
    func add(name: String?, content: String?, image: Data?, thumbnail: Data?) throws -> Theme

    func update(_ theme: Theme) throws

    func delete(_ theme: Theme) throws

    func reorder(_ orderedThemes: [Theme]) throws

    func tagsAlreadyStored(tags: [String]) -> [String]
}
