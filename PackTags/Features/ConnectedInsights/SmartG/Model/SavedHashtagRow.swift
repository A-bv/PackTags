struct SavedHashtagRow: Identifiable, Equatable {
    let title: String
    let timeLeft: String

    var id: String { title }
}
