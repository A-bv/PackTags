import SwiftUI
import NeumorphicSwiftUI

struct AnalyticsView: View {

    private enum Strings {
        static let analyticsTitle = "Analytics".localized()
        static let closeAnalytics = "Close analytics".localized()
        static let loadError = "Couldn't load analytics.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
        static let values = "Values".localized()
        static let rates = "Rates".localized()
    }

    private enum Symbols {
        static let values = "textformat.123"
        static let rates = "percent"
        static let info = "info.circle"
    }

    private enum Constants {
        static let headerVerticalSpacing: CGFloat = 2
        static let headerVerticalPadding: CGFloat = 4
        static let screenMargin: CGFloat = 20
        static let sectionSpacing: CGFloat = 10
        static let largestSectionSpacing: CGFloat = 56
        static let bottomMargin: CGFloat = 12
        static let barGradientColors: [Color] = [.brandAccentDeep, .brandAccentLight]
        static let headerAvatarSpacing: CGFloat = 12
        static let avatarDiameter: CGFloat = 40
        static let infoLineSpacing: CGFloat = 4
        static let modeToggleSpacing: CGFloat = 10
        static let smallestInfoScale: CGFloat = 0.85
    }

    @State var viewModel: AnalyticsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var monitor: NetworkMonitor

    init(viewModel: AnalyticsViewModel, monitor: NetworkMonitor = NetworkMonitor()) {
        _viewModel = State(initialValue: viewModel)
        _monitor = State(initialValue: monitor)
    }

    var body: some View {
        ZStack {
            Color.bgFillColor
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                loadOutcome
                    .frame(maxHeight: .infinity)
            }
        }
        .task {
            await viewModel.load()
        }
    }

    @ViewBuilder
    private var loadOutcome: some View {
        if !monitor.isConnected {
            OfflineView()
        } else if viewModel.loadFailed {
            errorRetryView
        } else if viewModel.profile == nil {
            LoadingView(loading: .constant(true))
        } else if let message = viewModel.emptyStateMessage {
            Text(message)
                .multilineTextAlignment(.center)
        } else {
            sectionsFittingTheScreen
        }
    }

    private var errorRetryView: some View {
        VStack(spacing: 16) {
            Text(Strings.loadError)
                .multilineTextAlignment(.center)
                .foregroundColor(Color(UIColor.label))
            Button {
                Task { await viewModel.load() }
            } label: {
                Text(Strings.retry)
                    .foregroundColor(.brandAccent)
            }
            .buttonStyle(NeumorphicButtonStyle())
        }
        .padding()
    }
}

// MARK: - User actions
private extension AnalyticsView {
    func pickMetric(_ metric: AnalyticsMetric) {
        if viewModel.selectMetric(metric) == .changed {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }

    func pickMode(values: Bool) {
        if viewModel.showValues(values) == .changed {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }
}

// MARK: - Header
private extension AnalyticsView {
    var header: some View {
        HStack(spacing: Constants.headerAvatarSpacing) {
            profileAvatar
            VStack(alignment: .leading, spacing: Constants.headerVerticalSpacing) {
                Text(Strings.analyticsTitle)
                    .font(.title2)
                    .foregroundColor(Color(UIColor.label))
                    .fontWeight(.bold)

                Text(viewModel.profileSubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer()
            backButton
        }
        .padding(.horizontal, Constants.screenMargin)
        .padding(.vertical, Constants.headerVerticalPadding)
    }

    var profileAvatar: some View {
        Text(viewModel.profileInitial)
            .font(.title3)
            .fontWeight(.bold)
            .foregroundColor(.brandAccent)
            .frame(width: Constants.avatarDiameter, height: Constants.avatarDiameter)
            .background(Circle().fill(Color.statsFillColor).neumorphicShadow())
    }

    var backButton: some View {
        CircleCloseButton(accessibilityLabel: Strings.closeAnalytics) {
            viewModel.resetToRawValues()
            dismiss()
        }
    }
}

// MARK: - Sections
private extension AnalyticsView {
    var sectionsFittingTheScreen: some View {
        ViewThatFits(in: .vertical) {
            sections(spreadOverTheScreen: true)
            ScrollView(.vertical, showsIndicators: false) {
                sections(spreadOverTheScreen: false)
            }
        }
    }

    func sections(spreadOverTheScreen: Bool) -> some View {
        VStack(spacing: spreadOverTheScreen ? 0 : Constants.sectionSpacing) {
            metricSelector
            sectionGap(spreadOverTheScreen)
            infoLines
            sectionGap(spreadOverTheScreen)
            performanceGauge
            if viewModel.performanceChart == .gaugeWithPostBars {
                sectionGap(spreadOverTheScreen)
                postBars
            }
            sectionGap(spreadOverTheScreen)
            OverviewGridView(items: viewModel.overviewItems)
        }
        .padding(.horizontal, Constants.screenMargin)
        .padding(.top, Constants.sectionSpacing)
        .padding(.bottom, Constants.bottomMargin)
    }

    @ViewBuilder
    func sectionGap(_ spreadOverTheScreen: Bool) -> some View {
        if spreadOverTheScreen {
            Spacer(minLength: Constants.sectionSpacing)
                .frame(maxHeight: Constants.largestSectionSpacing)
        }
    }

    var metricSelector: some View {
        HStack(alignment: .top) {
            metricToggle(.engagement)
            metricToggle(.reach)
            metricToggle(.views)
        }
    }

    func metricToggle(_ metric: AnalyticsMetric) -> some View {
        RoundToggle(
            systemName: viewModel.metricSymbolName(metric),
            caption: viewModel.metricLabel(metric),
            isOn: viewModel.metric == metric,
            onSelect: { pickMetric(metric) })
        .frame(maxWidth: .infinity)
    }

    var infoLines: some View {
        VStack(alignment: .leading, spacing: Constants.infoLineSpacing) {
            Text(viewModel.info.title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.brandAccent)
            FormulaView(parts: viewModel.info.formulaParts)
            Label(viewModel.info.message, systemImage: Symbols.info)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(Constants.smallestInfoScale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    var performanceGauge: some View {
        switch viewModel.performanceChart {
        case .singlePostCircle:
            gaugeBetweenTheModeToggles {
                MonoCircleView(monoCircleValue: viewModel.averageRate, isRate: viewModel.showsRates)
            }
        case .gaugeWithPostBars:
            gaugeBetweenTheModeToggles {
                HeroGaugeView(
                    fillFraction: viewModel.gaugeFillFraction,
                    averageFraction: viewModel.gaugeAverageFraction,
                    valueText: viewModel.gaugeValueText,
                    title: viewModel.gaugeTitle,
                    changeText: viewModel.gaugeChangeText,
                    comparisonText: viewModel.gaugeComparisonText,
                    averageMarkText: viewModel.gaugeAverageMarkText,
                    averageText: viewModel.gaugeAverageText,
                    direction: viewModel.gaugeComparison.direction)
            }
        case nil:
            EmptyView()
        }
    }

    var postBars: some View {
        PostBarsView(
            posts: viewModel.barChartData,
            selectedPostId: viewModel.selectedPostId,
            averageBarHeight: viewModel.averageBarHeight,
            colors: Constants.barGradientColors,
            caption: viewModel.selectedPostCaption,
            onSelect: { viewModel.selectPost(id: $0) })
    }

    func gaugeBetweenTheModeToggles(@ViewBuilder gauge: () -> some View) -> some View {
        ZStack {
            gauge()
                .frame(maxWidth: .infinity)
            HStack {
                sideColumn(holdsTheModeToggles: viewModel.gaugeAverageMarkIsOnTheRight)
                emptyColumn
                sideColumn(holdsTheModeToggles: !viewModel.gaugeAverageMarkIsOnTheRight)
            }
        }
    }

    @ViewBuilder
    func sideColumn(holdsTheModeToggles: Bool) -> some View {
        if holdsTheModeToggles {
            modeToggles
                .frame(maxWidth: .infinity)
        } else {
            emptyColumn
        }
    }

    var emptyColumn: some View {
        Spacer(minLength: 0)
            .frame(maxWidth: .infinity)
    }

    var modeToggles: some View {
        VStack(spacing: Constants.modeToggleSpacing) {
            modeToggle(isValues: true)
            modeToggle(isValues: false)
        }
    }

    func modeToggle(isValues: Bool) -> some View {
        RoundToggle(
            systemName: isValues ? Symbols.values : Symbols.rates,
            caption: isValues ? Strings.values : Strings.rates,
            isOn: viewModel.rawInsights == isValues,
            onSelect: { pickMode(values: isValues) })
    }
}

#Preview {
    AnalyticsView(viewModel: AnalyticsViewModel(gateway: UnavailableConnectedInsightsGateway()))
}
