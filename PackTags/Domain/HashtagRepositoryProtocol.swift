import Foundation

struct SavedHashtag: Equatable {
    let title: String
    let searchDate: Date
}

protocol HashtagRepositoryProtocol {
    func recordSearch(_ hashtag: String)
    func savedHashtags() -> [SavedHashtag]
}
