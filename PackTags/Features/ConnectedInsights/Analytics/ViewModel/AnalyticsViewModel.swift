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
        static let engagementRateFormula = "Engagement ÷ followers × 100".localized()
        static let reachRateFormula = "Engagement ÷ reach × 100".localized()
        static let viewsRateFormula = "Engagement ÷ views × 100".localized()
        static let reachFormula = "Accounts that saw the post".localized()
        static let viewsFormula = "Times the post was shown".localized()
        static let latestPost = "Latest post".localized()
        static let thisPost = "This post".localized()
        static let likesWord = "likes".localized()
        static let commentsWord = "comments".localized()
        static let savesWord = "saves".localized()
        static let sharesWord = "shares".localized()
        static let averagePerPost = "avg per post".localized()
        static let aboveAverage = "above your average".localized()
        static let belowAverage = "below your average".localized()
        static let inLineWithAverage = "in line with your average".localized()
        static let spokenLikes = "Likes, spoken".localized()
        static let spokenLikesWord = "likes, spoken".localized()
        static let spokenProfile = "%@, %@ followers".localized()
        static let spokenMetricSelection = "Metric selection".localized()
        static let spokenMetric = "Metric: %@".localized()
        static let spokenAverageOverPosts = "Your average over the last %d posts: %@".localized()
        static let spokenSelectedPost = "Selected post: %@".localized()
        static let spokenOnePostBeforeTheLatest = "1 post before the latest".localized()
        static let spokenPostsBeforeTheLatest = "%d posts before the latest".localized()
        static let spokenValueFor = "Value for %@: %@".localized()
        static let spokenPostReactions = "Likes: %@. Comments: %@.".localized()
        static let spokenTapABar = "Tap a bar to see a post.".localized()
        static let spokenSelectThePost = "Selectable bar. Double-tap to see this post.".localized()
        static let spokenSwitchTo = "Double-tap to switch to %@.".localized()
        static let spokenGoBackTo = "Double-tap to go back to %@.".localized()
        static let spokenAveragePerPost = "%@, average per post: %@".localized()
        static let spokenInformation = "Information".localized()
        static let spokenFigures = "Figures".localized()
        static let spokenPostSelection = "Post selection".localized()
        static let spokenAverages = "Averages".localized()
        static let spokenEquals = "%@ equals %@".localized()
        static let spokenPurpose = "Purpose: %@".localized()
        static let spokenTitledValue = "%@: %@".localized()
        // swiftlint:disable line_length
        static let engagementDefinition = "Reactions push the post up.".localized()
        static let reachDefinition = "How many different accounts saw it.".localized()
        static let viewsDefinition = "Views above reach: it was watched again.".localized()
        static let eRDefinition = "Compares your posts over time.".localized()
        static let eRRDefinition = "Does it please those who see it?".localized()
        static let eRVDefinition = "Do views turn into reactions?".localized()
        // swiftlint:enable line_length
    }

    private enum Constants {
        static let stalledLoadTimeout: Double = 15
    }

    private enum Symbols {
        static let likes = "suit.heart.fill"
        static let comments = "text.bubble.fill"
        static let saves = "bookmark.fill"
        static let shares = "paperplane.fill"
        static let reach = "person.2.fill"
        static let views = "eye.fill"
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
            systemImageName: Symbols.likes),
        AnalyticsOverviewModel(
            id: 1,
            title: Strings.comments,
            value: "0",
            systemImageName: Symbols.comments)]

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

    var gaugeAverageFraction: Double {
        guard maxRate > 0 else { return 0 }
        return min(averageRate / maxRate, 1)
    }

    var gaugeValueText: String {
        MetricFormatter.text(for: selectedRate, isRate: showsRates)
    }

    var gaugeAverageText: String {
        MetricFormatter.text(for: averageRate, isRate: showsRates)
    }

    var gaugeChangeText: String {
        gaugeComparison.direction == .inLine ? "" : "\(gaugeComparison.magnitudePercent)%"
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

    func metricSymbolName(_ metric: AnalyticsMetric) -> String {
        switch metric {
        case .engagement: return Symbols.likes
        case .reach: return Symbols.reach
        case .views: return Symbols.views
        }
    }

    var info: AnalyticsInfo { info(for: metric, showingValues: rawInsights) }

    private func info(for metric: AnalyticsMetric, showingValues: Bool) -> AnalyticsInfo {
        AnalyticsInfo(
            id: "\(metric)-\(showingValues)",
            title: infoTitle(for: metric, showingValues: showingValues),
            formulaParts: formulaParts(for: metric, showingValues: showingValues),
            message: infoMessage(for: metric, showingValues: showingValues))
    }

    private func formulaParts(for metric: AnalyticsMetric, showingValues: Bool) -> [FormulaPart] {
        guard metric == .engagement, showingValues else {
            return FormulaPart.parts(of: infoFormula(for: metric, showingValues: showingValues))
        }
        return FormulaPart.icons(adding: [
            (Strings.likesWord, Symbols.likes),
            (Strings.commentsWord, Symbols.comments),
            (Strings.savesWord, Symbols.saves),
            (Strings.sharesWord, Symbols.shares)])
    }

    private func infoFormula(for metric: AnalyticsMetric, showingValues: Bool) -> String {
        switch metric {
        case .engagement: return Strings.engagementRateFormula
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

    var selectedPostFigures: [PostFigure] {
        guard let profile = transformedProfile,
              profile.likesPerPost.indices.contains(selectedPostId),
              profile.commentsPerPost.indices.contains(selectedPostId)
        else { return [] }
        return [
            PostFigure(value: profile.likesPerPost[selectedPostId].formatted(), word: Strings.likesWord),
            PostFigure(value: profile.commentsPerPost[selectedPostId].formatted(), word: Strings.commentsWord),
        ]
    }

    var overviewItems: [AnalyticsOverviewItem] {
        let isSinglePost = transformedProfile?.postsCount == 1
        let spokenTitles = [Strings.spokenLikes, Strings.comments]
        return zip(overviewSectionData, spokenTitles).map { cell, spokenTitle in
            AnalyticsOverviewItem(
                id: cell.id,
                label: cell.title,
                value: cell.value,
                subtitle: isSinglePost ? " " : Strings.averagePerPost,
                systemImageName: cell.systemImageName,
                spokenLabel: String(
                    format: isSinglePost ? Strings.spokenTitledValue : Strings.spokenAveragePerPost,
                    spokenTitle,
                    cell.value))
        }
    }
}

// MARK: - VoiceOver

extension AnalyticsViewModel {
    var spokenProfile: String {
        let handle = transformedProfile?.username ?? ""
        guard let followers = transformedProfile?.followersCount, followers > 0 else { return handle }
        return String(format: Strings.spokenProfile, handle, followers.formatted())
    }

    var spokenMetricSelection: String {
        Strings.spokenMetricSelection
    }

    var spokenInformationSection: String {
        Strings.spokenInformation
    }

    var spokenFiguresSection: String {
        Strings.spokenFigures
    }

    var spokenPostSelectionSection: String {
        Strings.spokenPostSelection
    }

    var spokenAveragesSection: String {
        Strings.spokenAverages
    }

    var spokenInfo: String {
        "\(String(format: Strings.spokenEquals, info.title, spokenFormula)). \(String(format: Strings.spokenPurpose, info.message))"
    }

    var spokenGauge: String {
        let average = MetricFormatter.text(for: averageRate, isRate: showsRates)
        let postsCount = transformedProfile?.postsCount ?? 0
        return [
            String(format: Strings.spokenMetric, info.title),
            String(format: Strings.spokenAverageOverPosts, postsCount, average),
            String(format: Strings.spokenSelectedPost, spokenPosition(ofPost: selectedPostId)),
            "\(spokenValue(selectedRate)), \(gaugeComparisonText)"
        ].joined(separator: ". ")
    }

    var spokenSinglePostValue: String {
        spokenValue(averageRate)
    }

    var spokenRatesToggleHint: String {
        let otherTitle = infoTitle(for: metric, showingValues: showsRates)
        return String(format: showsRates ? Strings.spokenGoBackTo : Strings.spokenSwitchTo, otherTitle)
    }

    var spokenTapABar: String {
        Strings.spokenTapABar
    }

    var spokenSelectThePost: String {
        Strings.spokenSelectThePost
    }

    func spokenPosition(ofPost id: Int) -> String {
        switch id {
        case 0: return Strings.latestPost
        case 1: return Strings.spokenOnePostBeforeTheLatest
        default: return String(format: Strings.spokenPostsBeforeTheLatest, id)
        }
    }

    func spokenBarValue(ofPost post: BarChartPostModel) -> String {
        let value = spokenValue(Double(post.rate))
        guard post.id == selectedPostId, let reactions = spokenReactions(ofPost: post.id) else { return value }
        return "\(value). \(reactions)"
    }

    private var spokenFormula: String {
        guard metric == .engagement, rawInsights else {
            return infoFormula(for: metric, showingValues: rawInsights)
        }
        return [Strings.spokenLikesWord, Strings.commentsWord, Strings.savesWord, Strings.sharesWord]
            .joined(separator: " + ")
    }

    private func spokenValue(_ value: Double) -> String {
        String(format: Strings.spokenValueFor, info.title, MetricFormatter.text(for: value, isRate: showsRates))
    }

    private func spokenReactions(ofPost id: Int) -> String? {
        guard let profile = transformedProfile,
              profile.likesPerPost.indices.contains(id),
              profile.commentsPerPost.indices.contains(id)
        else { return nil }
        return String(format: Strings.spokenPostReactions, profile.likesPerPost[id].formatted(), profile.commentsPerPost[id].formatted())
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
