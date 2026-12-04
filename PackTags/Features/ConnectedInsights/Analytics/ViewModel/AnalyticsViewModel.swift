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
        static let eR = "Engagement rate".localized()
        static let eRR = "Engagement rate by reach".localized()
        static let eRV = "Engagement rate by views".localized()
        static let engagementRateFormula = "Interactions ÷ followers × 100".localized()
        static let reachRateFormula = "Interactions ÷ reach × 100".localized()
        static let viewsRateFormula = "Interactions ÷ views × 100".localized()
        static let engagementFormula = "Likes + comments + saves + shares".localized()
        static let reachFormula = "Accounts that saw the post".localized()
        static let viewsFormula = "Times the post was shown".localized()
        static let numberPerPost = "Number per post".localized()
        static let percentagePerPost = "Percentage per post".localized()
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
        static let engagementDefinition = "The more a post makes people react, the more Instagram shows it.".localized()
        static let reachDefinition = "The higher it is, the more new people discover you.".localized()
        static let viewsDefinition = "More views than reach means people watched the post again.".localized()
        static let eRDefinition = "Measures how interested your followers are in a post.".localized()
        static let eRRDefinition = "The share of people reached who reacted.".localized()
        static let eRVDefinition = "The number of reactions per 100 views.".localized()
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
        rawInsights ? Strings.numberPerPost : Strings.percentagePerPost
    }

    var info: AnalyticsInfo { info(for: metric, showingValues: rawInsights) }

    var infoInEveryState: [AnalyticsInfo] {
        AnalyticsMetric.allCases.flatMap { metric in
            [true, false].map { info(for: metric, showingValues: $0) }
        }
    }

    private func info(for metric: AnalyticsMetric, showingValues: Bool) -> AnalyticsInfo {
        AnalyticsInfo(
            id: "\(metric)-\(showingValues)",
            title: infoTitle(for: metric, showingValues: showingValues),
            formulaParts: FormulaPart.parts(of: infoFormula(for: metric, showingValues: showingValues)),
            message: infoMessage(for: metric, showingValues: showingValues))
    }

    private func infoFormula(for metric: AnalyticsMetric, showingValues: Bool) -> String {
        switch metric {
        case .engagement: return showingValues ? Strings.engagementFormula : Strings.engagementRateFormula
        case .reach: return showingValues ? Strings.reachFormula : Strings.reachRateFormula
        case .views: return showingValues ? Strings.viewsFormula : Strings.viewsRateFormula
        }
    }

    private func infoTitle(for metric: AnalyticsMetric, showingValues: Bool) -> String {
        switch metric {
        case .engagement: return showingValues ? Strings.engagement : Strings.eR
        case .reach: return showingValues ? Strings.reach : Strings.eRR
        case .views: return showingValues ? Strings.views : Strings.eRV
        }
    }

    private func infoMessage(for metric: AnalyticsMetric, showingValues: Bool) -> String {
        switch metric {
        case .engagement: return showingValues ? Strings.engagementDefinition : Strings.eRDefinition
        case .reach: return showingValues ? Strings.reachDefinition : Strings.eRRDefinition
        case .views: return showingValues ? Strings.viewsDefinition : Strings.eRVDefinition
        }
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
