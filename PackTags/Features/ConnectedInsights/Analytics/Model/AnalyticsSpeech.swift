import Foundation

struct AnalyticsSpeech {
    private enum Strings {
        static let notProvidedByInstagram = "not provided by Instagram".localized()
        static let profile = "%@, %@ followers".localized()
        static let selectedMetric = "Currently selected metric: %@".localized()
        static let selectedPost = "Selected post: %@".localized()
        static let position = "%d of %d".localized()
        static let latestPosition = "%d of %d, the latest".localized()
        static let oldestPosition = "%d of %d, the oldest".localized()
        static let postReactions = "Likes: %@. Comments: %@.".localized()
        static let latestPostResult = "%@ of your latest post: %@.".localized()
        static let postResult = "%@ of post %d of %d: %@.".localized()
        static let comparison = "That is %@, which is %@ over your last %d posts.".localized()
        static let information = "Information: %@".localized()
        static let equals = "%@ equals %@".localized()
        static let purpose = "Purpose: %@".localized()
    }

    let wording: AnalyticsMetricWording
    let profile: TransformedProfileModel?
    let selectedPostId: Int
    let selectedPost: TransformedProfileModel.MeasuredPost?
    let postCount: Int
    let comparisonWithTheAverage: String

    var profileSummary: String {
        let handle = profile?.username ?? ""
        guard let followers = profile?.followersCount, followers > 0 else { return handle }
        return String(format: Strings.profile, handle, followers.formatted())
    }

    func selectedMetric(after title: String) -> String {
        "\(title). \(String(format: Strings.selectedMetric, wording.title))"
    }

    var information: String {
        let formula = String(format: Strings.equals, wording.title, wording.spokenFormula)
        let purpose = String(format: Strings.purpose, wording.message)
        return String(format: Strings.information, "\(formula). \(purpose)")
    }

    var resultWithComparison: String {
        isSelectedFigureMissing ? result : "\(result) \(comparison)"
    }

    var result: String {
        let value = isSelectedFigureMissing
            ? Strings.notProvidedByInstagram
            : spoken(Double(selectedPost?.rate ?? 0))
        guard selectedPostId != 0 else {
            return String(format: Strings.latestPostResult, wording.title, value)
        }
        return String(format: Strings.postResult, wording.title, position(ofPost: selectedPostId), postCount, value)
    }

    var selectedPostWithReactions: String {
        [selection(ofPost: selectedPostId), reactions].compactMap { $0 }.joined(separator: ". ")
    }

    func selection(ofPost id: Int) -> String {
        let position = String(format: positionFormat(ofPost: id), position(ofPost: id), postCount)
        return String(format: Strings.selectedPost, position)
    }

    private var isSelectedFigureMissing: Bool {
        selectedPost.map { $0.rate == nil } ?? false
    }

    private var comparison: String {
        String(
            format: Strings.comparison,
            comparisonWithTheAverage,
            spoken(Double(profile?.averageRate ?? 0)),
            profile?.knownRates.count ?? 0)
    }

    private var reactions: String? {
        guard let selectedPost else { return nil }
        return String(
            format: Strings.postReactions, selectedPost.likes.formatted(), selectedPost.comments.formatted())
    }

    private func spoken(_ value: Double) -> String {
        MetricFormatter.spoken(for: value, isRate: !wording.showsValues)
    }

    private func position(ofPost id: Int) -> Int {
        postCount - id
    }

    private func positionFormat(ofPost id: Int) -> String {
        if id == 0 { return Strings.latestPosition }
        return position(ofPost: id) == 1 ? Strings.oldestPosition : Strings.position
    }
}
