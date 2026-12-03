import Foundation
import Observation
import ConnectedInsights

@MainActor
@Observable
final class AnalyticsViewModel {
    private enum Strings {
        static let likes = "Likes".localized()
        static let comments = "Comments".localized()
        static let noMedia = "No media have been posted yet\nas a Business/Creator account".localized()
        static let dataUnavailable = "Data unavailable\n\nOr\n\nLikely no new posts\nas a Business/Creator account".localized()
        static let followers = "followers".localized()
        static let engagement = "Engagement".localized()
        static let reach = "Reach".localized()
        static let views = "Views".localized()
        static let eR = "Engagement Rate (ER)".localized()
        static let eRR = "Engagement Rate by Reach (ERR)".localized()
        static let eRV = "Engagement Rate by Views (ER Views)".localized()
        static let ratioToFollower = "Interactions ÷ followers".localized()
        static let ratioByReach = "Interactions ÷ reach".localized()
        static let ratioByViews = "Interactions ÷ views".localized()
        static let engagementCaption = "Interactions per post".localized()
        static let reachCaption = "Accounts reached per post".localized()
        static let viewsCaption = "Views per post".localized()
        static let latestPost = "Latest post".localized()
        static let selectedPost = "Selected post".localized()
        static let thisPost = "This post".localized()
        static let likesWord = "likes".localized()
        static let commentsWord = "comments".localized()
        static let avgLikes = "Avg likes".localized()
        static let avgComments = "Avg comments".localized()
        static let perPost = "per post".localized()
        static let aboveAverage = "above your average".localized()
        static let belowAverage = "below your average".localized()
        static let inLineWithAverage = "in line with your average".localized()
        static let yourAverage = "your average".localized()
        // swiftlint:disable line_length
        static let engagementDefinition = "Engagement = likes + comments + saves + shares\n\nIt counts every interaction a post receives, as reported by Instagram.".localized()
        static let reachDefinition = "Reach is the total number of people (single accounts) who saw your content.".localized()
        static let viewsDefinition = "Views is how many times your content was played or shown. It is Instagram's metric that replaced the old Impressions, and it is counted separately from Reach, so it can be higher or lower than Reach.".localized()
        static let eRDefinition = "ER = interactions / followers × 100\n\nEngagement Rate compares the interactions a post receives to your number of followers.".localized()
        static let eRRDefinition = "ERR = interactions / reach × 100\n\nEngagement Rate by Reach compares the interactions a post receives to the accounts that saw it.".localized()
        static let eRVDefinition = "ER Views = interactions / views × 100\n\nEngagement Rate by Views compares the interactions a post receives to how many times it was shown. Views and Reach are counted differently, so ER Views can be higher or lower than your ERR.".localized()
        // swiftlint:enable line_length
    }

    private enum Constants {
        static let stalledLoadTimeout: Double = 15
    }

    @ObservationIgnored private let gateway: any ConnectedInsightsGatewayProtocol
    @ObservationIgnored private let loadTimeout: Double

    var metric: AnalyticsMetric = .engagement
    var rawInsights = true
    var selectedPostId = 0

    // MARK: - Live data
    var transformedProfile: TransformedProfileModel?
    var profile: Profile?
    var loadFailed = false

    var overviewSectionData = [
        AnalyticsOverviewModel(
            id: 0,
            title: Strings.likes,
            value: "0",
            systemImageName: "suit.heart.fill"),
        AnalyticsOverviewModel(
            id: 1,
            title: Strings.comments,
            value: "0",
            systemImageName: "text.bubble.fill")]

    var barChartData: [BarChartPostModel] = [BarChartPostModel(id: 0, post: "", rate: 0, rateText: "", barHeight: 0)]

    // MARK: - Init
    init(gateway: any ConnectedInsightsGatewayProtocol, loadTimeout: Double = Constants.stalledLoadTimeout) {
        self.gateway = gateway
        self.loadTimeout = loadTimeout
    }
}

// MARK: - Gauge values & comparison

extension AnalyticsViewModel {
    var averageRate: Double {
        Double(transformedProfile?.averageRate ?? 0)
    }

    var maxRate: Double {
        Double(safeMaxRate)
    }

    var selectedRate: Double {
        guard let rates = transformedProfile?.rates, rates.indices.contains(selectedPostId) else { return 0 }
        return Double(rates[selectedPostId] ?? 0)
    }

    var gaugeComparison: GaugeComparison {
        GaugeComparison(value: selectedRate, average: averageRate)
    }

    var gaugeFillFraction: Double {
        guard maxRate > 0 else { return 0 }
        return min(selectedRate / maxRate, 1)
    }

    var gaugeValueText: String {
        MetricFormatter.text(for: selectedRate, isRate: showsRates)
    }

    var gaugeAverageText: String {
        "\(Strings.yourAverage)  \(MetricFormatter.text(for: averageRate, isRate: showsRates))"
    }

    var gaugeComparisonText: String {
        switch gaugeComparison.direction {
        case .above: return "\(gaugeComparison.magnitudePercent)% \(Strings.aboveAverage)"
        case .below: return "\(gaugeComparison.magnitudePercent)% \(Strings.belowAverage)"
        case .inLine: return Strings.inLineWithAverage
        }
    }

    var averageBarHeight: CGFloat {
        BarChartPostModel.barHeight(rate: averageRate, maxRate: maxRate)
    }
}

// MARK: - Chart choice

extension AnalyticsViewModel {
    enum PerformanceChart {
        case singlePostCircle
        case gaugeWithPostBars
    }

    var performanceChart: PerformanceChart? {
        guard let postsCount = transformedProfile?.postsCount else { return nil }
        return postsCount == 1 ? .singlePostCircle : .gaugeWithPostBars
    }

    var showsRates: Bool {
        !rawInsights
    }

    var gaugeTitle: String {
        selectedPostId == 0 ? Strings.latestPost : Strings.thisPost
    }
}

// MARK: - Selection & mode changes

extension AnalyticsViewModel {
    func selectPost(id: Int) {
        selectedPostId = id
    }

    enum SelectionOutcome {
        case changed
        case alreadySelected
    }

    @discardableResult
    func selectMetric(_ metric: AnalyticsMetric) -> SelectionOutcome {
        guard self.metric != metric else { return .alreadySelected }
        self.metric = metric
        refreshFromCurrentProfile()
        return .changed
    }

    @discardableResult
    func showValues(_ values: Bool) -> SelectionOutcome {
        guard rawInsights != values else { return .alreadySelected }
        rawInsights = values
        refreshFromCurrentProfile()
        return .changed
    }

    func resetToRawValues() {
        rawInsights = true
    }
}

// MARK: - Display strings

extension AnalyticsViewModel {
    func metricLabel(_ metric: AnalyticsMetric) -> String {
        switch metric {
        case .engagement: return Strings.engagement
        case .reach: return Strings.reach
        case .views: return Strings.views
        }
    }

    var metricCaption: String {
        guard rawInsights else { return metricRatioSubtitle }
        switch metric {
        case .engagement: return Strings.engagementCaption
        case .reach: return Strings.reachCaption
        case .views: return Strings.viewsCaption
        }
    }

    private var metricRatioSubtitle: String {
        switch metric {
        case .engagement: return Strings.ratioToFollower
        case .reach: return Strings.ratioByReach
        case .views: return Strings.ratioByViews
        }
    }

    var infoTitle: String {
        switch metric {
        case .engagement: return rawInsights ? Strings.engagement : Strings.eR
        case .reach: return rawInsights ? Strings.reach : Strings.eRR
        case .views: return rawInsights ? Strings.views : Strings.eRV
        }
    }

    var infoMessage: String {
        switch metric {
        case .engagement: return withoutBlankLines(rawInsights ? Strings.engagementDefinition : Strings.eRDefinition)
        case .reach: return withoutBlankLines(rawInsights ? Strings.reachDefinition : Strings.eRRDefinition)
        case .views: return withoutBlankLines(rawInsights ? Strings.viewsDefinition : Strings.eRVDefinition)
        }
    }

    private func withoutBlankLines(_ definition: String) -> String {
        definition.replacingOccurrences(of: "\n\n", with: "\n")
    }

    var emptyStateMessage: String? {
        guard transformedProfile?.rates == Optional([]) else { return nil }
        return transformedProfile?.username != nil ? Strings.noMedia : Strings.dataUnavailable
    }

    var profileInitial: String {
        guard let first = transformedProfile?.username?.first else { return "?" }
        return String(first).uppercased()
    }

    var profileSubtitle: String {
        let handle = transformedProfile?.username.map { "@\($0)" } ?? " "
        guard let followers = transformedProfile?.followersCount, followers > 0 else { return handle }
        return "\(handle) · \(followers.formatted()) \(Strings.followers)"
    }

    var selectedPostCaption: String {
        guard let profile = transformedProfile,
              profile.likesPerPost.indices.contains(selectedPostId),
              profile.commentsPerPost.indices.contains(selectedPostId)
        else { return " " }
        let likes = profile.likesPerPost[selectedPostId]
        let comments = profile.commentsPerPost[selectedPostId]
        return "\(selectedPostLabel) · \(likes.formatted()) \(Strings.likesWord) · \(comments.formatted()) \(Strings.commentsWord)"
    }

    private var selectedPostLabel: String {
        selectedPostId == 0 ? Strings.latestPost : Strings.selectedPost
    }

    var overviewItems: [AnalyticsOverviewItem] {
        let isSinglePost = transformedProfile?.postsCount == 1
        return overviewSectionData.map { cell in
            AnalyticsOverviewItem(
                id: cell.id,
                label: isSinglePost ? cell.title : (cell.id == 0 ? Strings.avgLikes : Strings.avgComments),
                value: cell.value,
                subtitle: isSinglePost ? " " : Strings.perPost,
                systemImageName: cell.systemImageName)
        }
    }
}

// MARK: - Data loading & transformation

extension AnalyticsViewModel {
    func refreshFromCurrentProfile() {
        guard let profile else { return }
        load(profile: profile)
    }

    func load() async {
        loadFailed = false

        do {
            try await withThrowingTimeout(seconds: loadTimeout) { [self] in
                try await fetchProfileOnMainActor()
            }
        } catch is CancellationError {
            return
        } catch {
            AppLogger.insights.error("Failed to load analytics profile: \(error.localizedDescription, privacy: .private)")
            loadFailed = true
        }
    }

    private func fetchProfileOnMainActor() async throws {
        let interval = AppLogger.signposter.beginInterval("AnalyticsLoad")
        defer { AppLogger.signposter.endInterval("AnalyticsLoad", interval) }

        let profile = try await gateway.loadProfileForAnalytics(mediaLimit: 12)
        try Task.checkCancellation()
        load(profile: profile)
    }

    private func load(profile: Profile) {
        self.profile = profile
        transformedProfile = ProfileDataTransformer.transform(response: profile, metric: metric, rawInsights: rawInsights)
        updateData()
    }

    private func updateData() {
        fillGraphData()
        fillOverviewSectionData()
    }

    private func fillGraphData() {
        guard let rates = transformedProfile?.rates, !rates.isEmpty else {
            AppLogger.insights.info("No engagement rates available.")
            return
        }

        let maxRate = safeMaxRate
        barChartData = rates.enumerated().map { index, rate in
            let rate = rate ?? 0
            return BarChartPostModel(
                id: index,
                post: "\(index + 1)",
                rate: rate,
                rateText: MetricFormatter.compact(Double(rate)),
                barHeight: BarChartPostModel.barHeight(rate: rate, maxRate: maxRate))
        }
    }

    private func fillOverviewSectionData() {
        guard let rates = transformedProfile?.rates, !rates.isEmpty else {
            return
        }

        overviewSectionData[0].value = MetricFormatter.compact(transformedProfile?.averageLikes ?? 0)
        overviewSectionData[1].value = MetricFormatter.compact(transformedProfile?.averageComments ?? 0)
    }

    private var safeMaxRate: CGFloat {
        guard let max = transformedProfile?.maxRate, max != 0 else { return 1 }
        return max
    }
}
