struct RecentSearchRow: Identifiable, Equatable {
    let title: String
    let hashtag: String
    let shortTimeLeft: String
    let timeLeft: String

    var id: String { title }
}
