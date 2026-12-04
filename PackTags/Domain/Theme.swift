import Foundation

struct ThemeID: Hashable {
    let rawValue: URL
}

struct Theme: Identifiable, Equatable {
    let id: ThemeID
    var name: String?
    var content: String?
    var image: Data?
    var thumbnail: Data?
    var orderIndex: Int32
}
