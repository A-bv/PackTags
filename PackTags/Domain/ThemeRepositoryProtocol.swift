import Foundation

protocol ThemeRepositoryProtocol {
    func fetchAll() -> [Theme]

    func theme(withID id: ThemeID) -> Theme?

    @discardableResult
    func add(name: String?, content: String?, image: Data?, thumbnail: Data?) -> Theme

    func update(_ theme: Theme)

    func delete(_ theme: Theme)

    func reorder(_ orderedThemes: [Theme])

    func tagsAlreadyStored(tags: [String]) -> [String]
}
