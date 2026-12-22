import SwiftUI
import NeumorphicSwiftUI

struct AnalyticsView: View {

    private enum Strings {
        static let analyticsTitle = "Analytics".localized()
        static let closeAnalytics = "Close analytics".localized()
        static let loadError = "Couldn't load analytics.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
        static let rates = "Rates".localized()
        static let avg = "Avg".localized()
    }

    private enum Symbols {
        static let rates = "percent"
    }

    private enum Constants {
        static let headerVerticalSpacing: CGFloat = 2
        static let headerVerticalPadding: CGFloat = 8
        static let screenMargin: CGFloat = 20
        static let sectionSpacing: CGFloat = 12
        static let largestSectionSpacing: CGFloat = 56
        static let bottomMargin: CGFloat = 16
        static let barGradientColors: [Color] = [.brandAccentLight, .brandAccentDeep]
        static let headerAvatarSpacing: CGFloat = 12
        static let avatarDiameter: CGFloat = 40
        static let infoLineSpacing: CGFloat = 4
        static let fewestInfoMessageLines = 2
        static let smallestTextScale: CGFloat = 0.8
        static let averageLegendSpacing: CGFloat = 2
        static let averageSwatchSpacing: CGFloat = 4
        static let averageSwatchWidth: CGFloat = 12
        static let averageSwatchDash: [CGFloat] = [4, 3]
        static let averageSwatchOpacity: CGFloat = 0.6
        static let gaugeClearance: CGFloat = 8
    }

    @State var viewModel: AnalyticsViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
            scrollingWhenTooTall { errorRetryView }
        } else if viewModel.profile == nil {
            LoadingView(loading: .constant(true))
        } else if let message = viewModel.emptyStateMessage {
            scrollingWhenTooTall {
                Text(message)
                    .multilineTextAlignment(.center)
            }
        } else {
            scrollingWhenTooTall { sections }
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
                    .foregroundColor(.brandAccentForeground)
            }
            .buttonStyle(NeumorphicButtonStyle())
        }
        .padding()
    }
}

private extension AnalyticsView {
    var hasVeryLargeText: Bool {
        dynamicTypeSize.isAccessibilitySize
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

    func pickPost(id: Int) {
        if viewModel.selectPost(id: id) == .changed {
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }

    func slideAcrossTheBars(to fraction: CGFloat) {
        if viewModel.selectPost(atHorizontalFraction: fraction) == .changed {
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }
}

// MARK: - Header
private extension AnalyticsView {
    var header: some View {
        HStack(spacing: Constants.headerAvatarSpacing) {
            if !hasVeryLargeText {
                profileAvatar
            }
            VStack(alignment: .leading, spacing: Constants.headerVerticalSpacing) {
                Text(Strings.analyticsTitle)
                    .font(.title2)
                    .foregroundColor(Color(UIColor.label))
                    .fontWeight(.bold)
                    .accessibilityAddTraits(.isHeader)

                Text(viewModel.profileSubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondaryText)
                    .lineLimit(hasVeryLargeText ? nil : 1)
                    .minimumScaleFactor(Constants.smallestTextScale)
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
            .foregroundColor(.brandAccentForeground)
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
    func scrollingWhenTooTall(@ViewBuilder content: () -> some View) -> some View {
        let content = content()
        return GeometryReader { screen in
            ScrollView(.vertical, showsIndicators: false) {
                content
                    .frame(maxWidth: .infinity, minHeight: screen.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    var sections: some View {
        VStack(spacing: 0) {
            spokenSection(viewModel.spokenMetricSelection) { metricSelector }
            sectionGap
            spokenSection(viewModel.spokenInformationSection) { infoLines }
            sectionGap
            spokenSection(viewModel.spokenFiguresSection) { performanceGauge }
            if viewModel.performanceChart == .gaugeWithPostBars {
                sectionGap
                spokenSection(viewModel.spokenPostSelectionSection) { postBars }
            }
            sectionGap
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

    var sectionGap: some View {
        Spacer(minLength: Constants.sectionSpacing)
            .frame(maxHeight: Constants.largestSectionSpacing)
    }

    var metricSelector: some View {
        metricLayout {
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
        .frame(maxWidth: .infinity, alignment: hasVeryLargeText ? .leading : .center)
    }

    var metricLayout: AnyLayout {
        hasVeryLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Constants.sectionSpacing))
            : AnyLayout(HStackLayout(alignment: .top))
    }

    var infoLines: some View {
        VStack(alignment: .leading, spacing: Constants.infoLineSpacing) {
            FormulaView(parts: viewModel.info.formulaParts)
                .lineLimit(hasVeryLargeText ? nil : 1)
            Text(viewModel.info.message)
                .font(.subheadline)
                .foregroundColor(.secondaryText)
                .lineLimit(Constants.fewestInfoMessageLines...)
        }
        .minimumScaleFactor(Constants.smallestTextScale)
        .analyticsWell()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.spokenInfo)
    }

    @ViewBuilder
    var performanceGauge: some View {
        switch viewModel.performanceChart {
        case .singlePostCircle:
            gaugeBesideTheRatesToggle(showsTheAverage: false) {
                MonoCircleView(monoCircleValue: viewModel.averageRate, isRate: viewModel.showsRates)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(viewModel.spokenSinglePostValue)
            }
        case .gaugeWithPostBars:
            gaugeBesideTheRatesToggle(showsTheAverage: true) {
                HeroGaugeView(
                    fillFraction: viewModel.gaugeFillFraction,
                    averageFraction: viewModel.gaugeAverageFraction,
                    valueText: viewModel.gaugeValueText,
                    title: viewModel.gaugeTitle,
                    changeText: viewModel.gaugeChangeText,
                    spokenSummary: viewModel.spokenGauge,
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
            figures: viewModel.selectedPostFigures,
            spokenTapABar: viewModel.spokenTapABar,
            spokenSelectThePost: viewModel.spokenSelectThePost,
            spokenPosition: viewModel.spokenPosition(ofPost:),
            spokenValue: viewModel.spokenBarValue(ofPost:),
            onSelect: pickPost(id:),
            onSlide: slideAcrossTheBars(to:))
    }

    func gaugeBesideTheRatesToggle(showsTheAverage: Bool, @ViewBuilder gauge: () -> some View) -> some View {
        Group {
            if hasVeryLargeText {
                VStack(spacing: Constants.sectionSpacing) {
                    gauge()
                        .accessibilitySortPriority(1)
                    if showsTheAverage {
                        averageLegend
                    }
                    ratesToggle
                }
                .frame(maxWidth: .infinity)
            } else {
                gaugeBetweenTheAverageAndTheRatesToggle(showsTheAverage: showsTheAverage, gauge: gauge)
            }
        }
        .accessibilityElement(children: .contain)
    }

    func gaugeBetweenTheAverageAndTheRatesToggle(
        showsTheAverage: Bool,
        @ViewBuilder gauge: () -> some View
    ) -> some View {
        ZStack {
            gauge()
                .frame(maxWidth: .infinity)
                .accessibilitySortPriority(1)
            HStack(spacing: 0) {
                averageLegend
                    .opacity(showsTheAverage ? 1 : 0)
                    .padding(.trailing, Constants.gaugeClearance)
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
                    .frame(width: HeroGaugeView.diameter)
                ratesToggle
                    .frame(maxWidth: .infinity)
            }
        }
    }

    var averageLegend: some View {
        VStack(spacing: Constants.averageLegendSpacing) {
            Text(viewModel.gaugeAverageText)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundColor(Color(UIColor.label))
            HStack(spacing: Constants.averageSwatchSpacing) {
                HorizontalLine()
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: Constants.averageSwatchDash))
                    .foregroundColor(Color.secondary.opacity(Constants.averageSwatchOpacity))
                    .frame(width: Constants.averageSwatchWidth, height: 1)
                Text(Strings.avg)
                    .font(.footnote)
                    .foregroundColor(.secondaryText)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(Constants.smallestTextScale)
        .accessibilityHidden(true)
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
