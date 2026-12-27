import Foundation
import Observation
import ConnectedInsights

@MainActor
@Observable
final class AnalyticsViewModel {
    private enum Strings {
        static let likes = "Likes".localized()
        static let comments = "Comments".localized()
        static let noMedia = "No media have been posted yet\nas a Business or Creator account".localized()
        static let dataUnavailable = "Data unavailable\n\nOr\n\nLikely no new posts\nas a Business or Creator account".localized()
        static let followers = "followers".localized()
        static let latestPost = "Latest post".localized()
        static let missingFigure = "-"
        static let notProvided = "Not provided".localized()
        static let postPosition = "Post %d of %d".localized()
        static let likesWord = "likes".localized()
        static let commentsWord = "comments".localized()
        static let aboveAverage = "above your average".localized()
        static let belowAverage = "below your average".localized()
        static let inLineWithAverage = "in line with your average".localized()
        static let spokenLikes = "Likes, spoken".localized()
        static let metricSelection = "Metric selection".localized()
        static let postSelection = "Post selection".localized()
        static let postResult = "Post result".localized()
        static let loadError = "Couldn't load analytics.\nCheck your connection and try again.".localized()
        static let averagePerPost = "Average per post".localized()
        static let reactions = "Reactions".localized()
        static let spokenPostSelector = "Post selector".localized()
        static let spokenAveragePerPost = "%@, average per post: %@".localized()
        static let spokenTitledValue = "%@: %@".localized()
    }

    private enum Constants {
        static let stalledLoadTimeout: Double = 15
    }

    @ObservationIgnored private let gateway: any ConnectedInsightsGatewayProtocol
    @ObservationIgnored private let loadTimeout: Double
    @ObservationIgnored private let askToLogIn: AskToLogIn

    var metric: AnalyticsMetric = .engagement
    var rawInsights = true
    var selectedPostId = 0

    // MARK: - Live data
    var transformedProfile: TransformedProfileModel?
    var profile: Profile?
    private(set) var failure: InsightsFailure?

    var overviewSectionData = [
        AnalyticsOverviewModel(
            id: 0,
            title: Strings.likes,
            value: "0",
            systemImageName: AnalyticsSymbols.likes),
        AnalyticsOverviewModel(
            id: 1,
            title: Strings.comments,
            value: "0",
            systemImageName: AnalyticsSymbols.comments)]

    var barChartData: [BarChartPostModel] = [BarChartPostModel(id: 0, post: "", rate: 0, rateText: "", barHeight: 0)]

    // MARK: - Init
    init(
        gateway: any ConnectedInsightsGatewayProtocol,
        loadTimeout: Double = Constants.stalledLoadTimeout,
        askToLogIn: @escaping AskToLogIn = { _ in }
    ) {
        self.gateway = gateway
        self.loadTimeout = loadTimeout
        self.askToLogIn = askToLogIn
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
        Double(measuredPost(withID: selectedPostId)?.rate ?? 0)
    }

    private var isSelectedFigureMissing: Bool {
        guard let post = measuredPost(withID: selectedPostId) else { return false }
        return post.rate == nil
    }

    private var isAverageMissing: Bool {
        transformedProfile?.knownRates.isEmpty == true
    }

    var gaugeComparison: GaugeComparison {
        GaugeComparison(value: selectedRate, average: averageRate)
    }

    var gaugeDirection: GaugeComparisonDirection? {
        isSelectedFigureMissing ? nil : gaugeComparison.direction
    }

    var gaugeFillFraction: Double {
        guard maxRate > 0 else { return 0 }
        return min(selectedRate / maxRate, 1)
    }

    var gaugeAverageFraction: Double {
        guard maxRate > 0 else { return 0 }
        return min(averageRate / maxRate, 1)
    }

    var gaugeValueText: String {
        isSelectedFigureMissing ? Strings.missingFigure : MetricFormatter.text(for: selectedRate, isRate: showsRates)
    }

    var gaugeAverageText: String {
        isAverageMissing ? Strings.missingFigure : MetricFormatter.text(for: averageRate, isRate: showsRates)
    }

    var gaugeChangeText: String {
        guard !isSelectedFigureMissing else { return Strings.notProvided }
        return gaugeComparison.direction == .inLine ? "" : "\(gaugeComparison.magnitudePercent)%"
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
        guard transformedProfile != nil else { return nil }
        return hasASinglePost ? .singlePostCircle : .gaugeWithPostBars
    }

    var showsRates: Bool {
        !rawInsights
    }

    var gaugeTitle: String {
        guard selectedPostId != 0 else { return Strings.latestPost }
        return String(format: Strings.postPosition, barChartData.count - selectedPostId, barChartData.count)
    }

    private var hasASinglePost: Bool {
        transformedProfile?.posts.count == 1
    }
}

// MARK: - Section titles

extension AnalyticsViewModel {
    var metricSelectionTitle: String { Strings.metricSelection }

    var spokenMetricSelectionTitle: String {
        speech.selectedMetric(after: metricSelectionTitle)
    }

    var postSelectionTitle: String { Strings.postSelection }

    var resultTitle: String { Strings.postResult }

    var averagesTitle: String {
        hasASinglePost ? Strings.reactions : Strings.averagePerPost
    }
}

// MARK: - Selection & mode changes

extension AnalyticsViewModel {
    @discardableResult
    func selectPost(id: Int) -> SelectionOutcome {
        guard id != selectedPostId else { return .alreadySelected }
        selectedPostId = id
        return .changed
    }

    @discardableResult
    func selectPost(atHorizontalFraction fraction: CGFloat) -> SelectionOutcome {
        let count = barChartData.count
        guard count > 0 else { return .alreadySelected }
        let indexFromTheOldest = min(max(Int(fraction * CGFloat(count)), 0), count - 1)
        let id = barChartData[count - 1 - indexFromTheOldest].id
        guard id != selectedPostId else { return .alreadySelected }
        selectedPostId = id
        return .changed
    }

    func isBesideTheSelectedPost(_ id: Int) -> Bool {
        abs(id - selectedPostId) == 1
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
        AnalyticsMetricWording.label(of: metric)
    }

    func metricSymbolName(_ metric: AnalyticsMetric) -> String {
        AnalyticsMetricWording.symbolName(of: metric)
    }

    var info: AnalyticsInfo { wording.info }

    private var wording: AnalyticsMetricWording {
        AnalyticsMetricWording(metric: metric, showsValues: rawInsights)
    }

    var emptyStateMessage: String? {
        guard let transformedProfile, transformedProfile.posts.isEmpty else { return nil }
        return transformedProfile.username != nil ? Strings.noMedia : Strings.dataUnavailable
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

    var selectedPostFigures: [PostFigure] {
        guard let post = measuredPost(withID: selectedPostId) else { return [] }
        return [
            PostFigure(value: post.likes.formatted(), word: Strings.likesWord),
            PostFigure(value: post.comments.formatted(), word: Strings.commentsWord)
        ]
    }

    var overviewItems: [AnalyticsOverviewItem] {
        let spokenTitles = [Strings.spokenLikes, Strings.comments]
        return zip(overviewSectionData, spokenTitles).map { cell, spokenTitle in
            AnalyticsOverviewItem(
                id: cell.id,
                label: cell.title,
                value: cell.value,
                systemImageName: cell.systemImageName,
                spokenLabel: String(
                    format: hasASinglePost ? Strings.spokenTitledValue : Strings.spokenAveragePerPost,
                    spokenTitle,
                    cell.value))
        }
    }
}

// MARK: - VoiceOver

extension AnalyticsViewModel {
    var spokenProfile: String { speech.profileSummary }

    var spokenInfo: String { speech.information }

    var spokenResult: String { speech.resultWithComparison }

    var spokenSinglePostResult: String { speech.result }

    var spokenRatesToggle: String {
        AnalyticsMetricWording(metric: metric, showsValues: false).title
    }

    var spokenPostSelector: String { Strings.spokenPostSelector }

    var spokenSelectedPost: String { speech.selectedPostWithReactions }

    func spokenSelection(ofPost id: Int) -> String { speech.selection(ofPost: id) }

    private var speech: AnalyticsSpeech {
        AnalyticsSpeech(
            wording: wording,
            profile: transformedProfile,
            selectedPostId: selectedPostId,
            selectedPost: measuredPost(withID: selectedPostId),
            postCount: barChartData.count,
            comparisonWithTheAverage: gaugeComparisonText)
    }
}

// MARK: - Data loading & transformation

extension AnalyticsViewModel {
    func refreshFromCurrentProfile() {
        guard let profile else { return }
        load(profile: profile)
    }

    func load() async {
        failure = nil

        do {
            try await withThrowingTimeout(seconds: loadTimeout) { [self] in
                try await fetchProfileOnMainActor()
            }
        } catch is CancellationError {
            return
        } catch {
            AppLogger.insights.error("Failed to load analytics profile: \(error.localizedDescription, privacy: .private)")
            failure = InsightsFailure(error)
        }
    }

    var failureMessage: String? {
        failure?.message(whenOffline: Strings.loadError)
    }

    func recoverFromFailure() async {
        guard failure == .sessionExpired else { return await load() }
        askToLogIn { Task { await self.load() } }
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
        guard let posts = transformedProfile?.posts, !posts.isEmpty else {
            AppLogger.insights.info("No engagement rates available.")
            return
        }

        let maxRate = safeMaxRate
        barChartData = posts.enumerated().map { index, post in
            let rate = post.rate ?? 0
            return BarChartPostModel(
                id: index,
                post: "\(index + 1)",
                rate: rate,
                rateText: post.rate == nil ? Strings.missingFigure : MetricFormatter.compact(Double(rate)),
                barHeight: BarChartPostModel.barHeight(rate: rate, maxRate: maxRate))
        }
    }

    private func fillOverviewSectionData() {
        guard let transformedProfile, !transformedProfile.posts.isEmpty else { return }

        overviewSectionData[0].value = MetricFormatter.compact(transformedProfile.averageLikes)
        overviewSectionData[1].value = MetricFormatter.compact(transformedProfile.averageComments)
    }

    private func measuredPost(withID id: Int) -> TransformedProfileModel.MeasuredPost? {
        guard let posts = transformedProfile?.posts, posts.indices.contains(id) else { return nil }
        return posts[id]
    }

    private var safeMaxRate: CGFloat {
        guard let max = transformedProfile?.maxRate, max != 0 else { return 1 }
        return max
    }
}
