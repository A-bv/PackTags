import Foundation

struct SavedHashtag: Equatable {
    let title: String
    let searchDate: Date

    static func isSameSearch(_ title: String, as otherTitle: String) -> Bool {
        nameSentToInstagram(title) == nameSentToInstagram(otherTitle)
    }

    private static func nameSentToInstagram(_ title: String) -> String {
        title.filter { $0 != "#" }.lowercased()
    }
}

protocol HashtagRepositoryProtocol {
    func recordSearch(_ hashtag: String)
    func savedHashtags() -> [SavedHashtag]
}
