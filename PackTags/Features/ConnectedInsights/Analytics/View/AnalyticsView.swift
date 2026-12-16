import SwiftUI
import NeumorphicSwiftUI

struct AnalyticsView: View {

    private enum Strings {
        static let analyticsTitle = "Analytics".localized()
        static let closeAnalytics = "Close analytics".localized()
        static let loadError = "Couldn't load analytics.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
        static let rates = "Rates".localized()
    }

    private enum Symbols {
        static let rates = "percent"
        static let info = "info.circle"
    }

    private enum Coordinates {
        static let gaugeRow = "gaugeRow"
    }

    private enum Constants {
        static let headerVerticalSpacing: CGFloat = 2
        static let headerVerticalPadding: CGFloat = 4
        static let screenMargin: CGFloat = 20
        static let sectionSpacing: CGFloat = 10
        static let largestSectionSpacing: CGFloat = 80
        static let bottomMargin: CGFloat = 12
        static let barGradientColors: [Color] = [.brandAccentDeep, .brandAccentLight]
        static let headerAvatarSpacing: CGFloat = 12
        static let avatarDiameter: CGFloat = 40
        static let infoLineSpacing: CGFloat = 4
        static let infoIconSpacing: CGFloat = 8
        static let smallestInfoScale: CGFloat = 0.85
    }

    @State var viewModel: AnalyticsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var monitor: NetworkMonitor
    @State private var ratesToggleFrame = CGRect.zero
    @State private var gaugeRowSize = CGSize.zero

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

    func toggleRates() {
        viewModel.showValues(viewModel.showsRates)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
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
                    .accessibilityAddTraits(.isHeader)

                Text(viewModel.profileSubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityLabel(viewModel.spokenProfile)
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
            .accessibilityHidden(true)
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
            spokenSection(viewModel.spokenMetricSelection) { metricSelector }
            sectionGap(spreadOverTheScreen)
            spokenSection(viewModel.spokenInformationSection) { infoLines }
            sectionGap(spreadOverTheScreen)
            spokenSection(viewModel.spokenFiguresSection) { performanceGauge }
            if viewModel.performanceChart == .gaugeWithPostBars {
                sectionGap(spreadOverTheScreen)
                spokenSection(viewModel.spokenPostSelectionSection) { postBars }
            }
            sectionGap(spreadOverTheScreen)
            spokenSection(viewModel.spokenAveragesSection) { OverviewGridView(items: viewModel.overviewItems) }
        }
        .padding(.horizontal, Constants.screenMargin)
        .padding(.top, Constants.sectionSpacing)
        .padding(.bottom, Constants.bottomMargin)
    }

    func spokenSection(_ name: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(name)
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
        HStack(alignment: .firstTextBaseline, spacing: Constants.infoIconSpacing) {
            Image(systemName: Symbols.info)
                .font(.subheadline)
                .foregroundColor(.secondary)
            VStack(alignment: .leading, spacing: Constants.infoLineSpacing) {
                Text(viewModel.info.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.brandAccent)
                    .lineLimit(1)
                formulaKeepingTheIconHeight
                Text(viewModel.info.message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2, reservesSpace: true)
            }
        }
        .minimumScaleFactor(Constants.smallestInfoScale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.spokenInfo)
    }

    var formulaKeepingTheIconHeight: some View {
        HStack(spacing: 0) {
            Image(systemName: Symbols.info)
                .font(.subheadline)
                .frame(width: 0)
                .hidden()
            FormulaView(parts: viewModel.info.formulaParts)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    var performanceGauge: some View {
        switch viewModel.performanceChart {
        case .singlePostCircle:
            gaugeBesideTheRatesToggle { _ in
                MonoCircleView(monoCircleValue: viewModel.averageRate, isRate: viewModel.showsRates)
            }
        case .gaugeWithPostBars:
            gaugeBesideTheRatesToggle { ratesToggleZone in
                HeroGaugeView(
                    fillFraction: viewModel.gaugeFillFraction,
                    averageFraction: viewModel.gaugeAverageFraction,
                    valueText: viewModel.gaugeValueText,
                    title: viewModel.gaugeTitle,
                    changeText: viewModel.gaugeChangeText,
                    averageMarkText: viewModel.gaugeAverageMarkText,
                    spokenSummary: viewModel.spokenGauge,
                    direction: viewModel.gaugeComparison.direction,
                    keepClear: ratesToggleZone,
                    availableHalfWidth: gaugeRowSize.width / 2)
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
            spokenTapABar: viewModel.spokenTapABar,
            spokenSelectThePost: viewModel.spokenSelectThePost,
            spokenPosition: viewModel.spokenPosition(ofPost:),
            spokenValue: viewModel.spokenBarValue(ofPost:),
            onSelect: { viewModel.selectPost(id: $0) })
    }

    func gaugeBesideTheRatesToggle(@ViewBuilder gauge: (CGRect) -> some View) -> some View {
        ZStack {
            gauge(ratesToggleZoneAroundTheGaugeCenter)
                .frame(maxWidth: .infinity)
                .accessibilitySortPriority(1)
            HStack(spacing: 0) {
                emptyColumn
                emptyColumn
                ratesToggle
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Coordinates.gaugeRow)) } action: { ratesToggleFrame = $0 }
                    .frame(maxWidth: .infinity)
            }
        }
        .coordinateSpace(.named(Coordinates.gaugeRow))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { gaugeRowSize = $0 }
        .accessibilityElement(children: .contain)
    }

    var ratesToggleZoneAroundTheGaugeCenter: CGRect {
        guard ratesToggleFrame != .zero else { return .null }
        return ratesToggleFrame.offsetBy(dx: -gaugeRowSize.width / 2, dy: -gaugeRowSize.height / 2)
    }

    var emptyColumn: some View {
        Spacer(minLength: 0)
            .frame(maxWidth: .infinity)
    }

    var ratesToggle: some View {
        RoundToggle(
            systemName: Symbols.rates,
            caption: Strings.rates,
            isOn: viewModel.showsRates,
            spokenHint: viewModel.spokenRatesToggleHint,
            onSelect: toggleRates)
    }
}

#Preview {
    AnalyticsView(viewModel: AnalyticsViewModel(gateway: UnavailableConnectedInsightsGateway()))
}
