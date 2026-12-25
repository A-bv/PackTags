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
        static let spacingInsideASection: CGFloat = 12
        static let smallestSectionGap: CGFloat = 20
        static let largestSectionGap: CGFloat = 56
        static let bottomMargin: CGFloat = 16
        static let barGradientColors: [Color] = [.brandAccentLight, .brandAccentDeep]
        static let headerAvatarSpacing: CGFloat = 12
        static let avatarDiameter: CGFloat = 40
        static let infoLineSpacing: CGFloat = 4
        static let infoSymbolSpacing: CGFloat = 6
        static let separatorHeight: CGFloat = 32
        static let separatorTopPadding: CGFloat = 12
        static let separatorOpacity: CGFloat = 0.4
        static let infoSymbol = "info.circle"
        static let fewestInfoMessageLines = 2
        static let smallestTextScale: CGFloat = 0.8
        static let averageLegendSpacing: CGFloat = 2
        static let averageSwatchSpacing: CGFloat = 4
        static let averageSwatchWidth: CGFloat = 12
        static let averageSwatchDash: [CGFloat] = [4, 3]
        static let averageSwatchOpacity: CGFloat = 0.6
        static let shownSymbolSpacing: CGFloat = 4
        static let gaugeClearance: CGFloat = 8
    }

    @State var viewModel: AnalyticsViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var monitor: NetworkMonitor
    @State private var isChoosingPost = false
    @State private var ratesToggleCount = 0
    @AccessibilityFocusState private var spokenElement: SpokenElement?

    private enum SpokenElement {
        case title
        case result
    }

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
            spokenElement = .title
        }
        .task(id: ratesToggleCount) {
            guard ratesToggleCount > 0 else { return }
            await VoiceOver.announceAfterTheNewState(viewModel.spokenInfo)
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
        ratesToggleCount += 1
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
                    .accessibilityFocused($spokenElement, equals: .title)

                Text(viewModel.profileSubtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondaryText)
                    .lineLimit(hasVeryLargeText ? nil : 1)
                    .minimumScaleFactor(Constants.smallestTextScale)
                    .accessibilityLabel(viewModel.spokenProfile)
            }
            .accessibilityElement(children: .contain)
            .accessibilityHidden(isChoosingPost)
            Spacer()
            backButton
                .accessibilityElement(children: .contain)
                .accessibilityHidden(isChoosingPost)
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
            .scrollDisabled(isChoosingPost)
        }
    }

    var sections: some View {
        VStack(spacing: 0) {
            sectionGap
            titledSection(viewModel.resultTitle) { performanceGauge }
                .accessibilityHidden(isChoosingPost)
            sectionGap
            titledSection(viewModel.metricSelectionTitle, spokenTitle: viewModel.spokenMetricSelectionTitle) {
                metricsAndRates
                infoLines
                    .analyticsWell()
            }
            .accessibilityHidden(isChoosingPost)
            if viewModel.performanceChart == .gaugeWithPostBars {
                sectionGap
                postSelection
            }
            sectionGap
            titledSection(viewModel.averagesTitle) { OverviewGridView(items: viewModel.overviewItems) }
                .accessibilityHidden(isChoosingPost)
        }
        .padding(.horizontal, Constants.screenMargin)
        .padding(.bottom, Constants.bottomMargin)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    func titledSection(_ title: String, spokenTitle: String? = nil, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Constants.spacingInsideASection) {
            sectionTitle(title)
                .accessibilityLabel(spokenTitle ?? title)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    var postSelection: some View {
        VStack(alignment: .leading, spacing: Constants.spacingInsideASection) {
            sectionTitle(viewModel.postSelectionTitle)
                .accessibilityElement(children: .contain)
                .accessibilityHidden(isChoosingPost)
            postBars
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(Color(UIColor.label))
            .accessibilityAddTraits(.isHeader)
    }

    var sectionGap: some View {
        Spacer(minLength: Constants.smallestSectionGap)
            .frame(maxHeight: Constants.largestSectionGap)
    }

    var metricsAndRates: some View {
        togglesLayout {
            metricToggle(.engagement)
            metricToggle(.reach)
            metricToggle(.views)
            ratesToggle
                .frame(maxWidth: .infinity, alignment: hasVeryLargeText ? .leading : .center)
                .overlay(alignment: .topLeading) {
                    if !hasVeryLargeText { metricsAndRatesSeparator }
                }
        }
    }

    var metricsAndRatesSeparator: some View {
        Color.secondary.opacity(Constants.separatorOpacity)
            .frame(width: 1, height: Constants.separatorHeight)
            .padding(.top, Constants.separatorTopPadding)
    }

    func metricToggle(_ metric: AnalyticsMetric) -> some View {
        RoundToggle(
            systemName: viewModel.metricSymbolName(metric),
            caption: viewModel.metricLabel(metric),
            isOn: viewModel.metric == metric,
            onSelect: { pickMetric(metric) })
        .frame(maxWidth: .infinity, alignment: hasVeryLargeText ? .leading : .center)
    }

    var togglesLayout: AnyLayout {
        hasVeryLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Constants.spacingInsideASection))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
    }

    var infoLines: some View {
        HStack(alignment: .firstTextBaseline, spacing: Constants.infoSymbolSpacing) {
            Image(systemName: Constants.infoSymbol)
                .font(.subheadline)
                .foregroundColor(.secondaryText)
            VStack(alignment: .leading, spacing: Constants.infoLineSpacing) {
                FormulaView(parts: viewModel.info.formulaParts)
                    .lineLimit(hasVeryLargeText ? nil : 1)
                    .fixedSize(horizontal: false, vertical: true)
                Text(viewModel.info.message)
                    .font(.subheadline)
                    .foregroundColor(.secondaryText)
                    .lineLimit(Constants.fewestInfoMessageLines...)
            }
        }
        .minimumScaleFactor(Constants.smallestTextScale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.spokenInfo)
    }

    @ViewBuilder
    var performanceGauge: some View {
        switch viewModel.performanceChart {
        case .singlePostCircle:
            MonoCircleView(monoCircleValue: viewModel.averageRate, isRate: viewModel.showsRates)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(viewModel.spokenSinglePostResult)
        case .gaugeWithPostBars:
            gaugeBesideTheAverage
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
            spokenSelector: viewModel.spokenPostSelector,
            spokenSelectedPost: viewModel.spokenSelectedPost,
            spokenPosition: viewModel.spokenSelection(ofPost:),
            isChoosingPost: $isChoosingPost,
            onSlide: slideAcrossTheBars(to:),
            isBesideTheSelectedPost: viewModel.isBesideTheSelectedPost,
            onSelect: pickPost(id:),
            onConfirm: { spokenElement = .result })
    }

    @ViewBuilder
    var gaugeBesideTheAverage: some View {
        if hasVeryLargeText {
            VStack(spacing: Constants.spacingInsideASection) {
                selectedPostGauge
                averageLegend
                shownMetric
            }
            .frame(maxWidth: .infinity)
        } else {
            HStack(spacing: Constants.gaugeClearance) {
                averageLegend
                    .frame(maxWidth: .infinity)
                selectedPostGauge
                shownMetric
                    .frame(maxWidth: .infinity)
            }
        }
    }

    var selectedPostGauge: some View {
        HeroGaugeView(
            fillFraction: viewModel.gaugeFillFraction,
            averageFraction: viewModel.gaugeAverageFraction,
            valueText: viewModel.gaugeValueText,
            title: viewModel.gaugeTitle,
            changeText: viewModel.gaugeChangeText,
            spokenSummary: viewModel.spokenResult,
            direction: viewModel.gaugeComparison.direction)
        .accessibilityFocused($spokenElement, equals: .result)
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

    var shownMetric: some View {
        VStack(spacing: Constants.averageLegendSpacing) {
            Text(verbatim: "0")
                .hidden()
                .overlay { shownMetricSymbols.fixedSize() }
                .font(.subheadline.weight(.semibold))
            Text(viewModel.metricLabel(viewModel.metric))
                .font(.footnote)
                .foregroundColor(.secondaryText)
        }
        .lineLimit(1)
        .minimumScaleFactor(Constants.smallestTextScale)
        .accessibilityHidden(true)
    }

    var shownMetricSymbols: some View {
        HStack(spacing: Constants.shownSymbolSpacing) {
            Image(systemName: viewModel.metricSymbolName(viewModel.metric))
            if viewModel.showsRates {
                Image(systemName: Symbols.rates)
            }
        }
        .foregroundColor(.brandAccentForeground)
    }

    var ratesToggle: some View {
        RoundToggle(
            systemName: Symbols.rates,
            caption: Strings.rates,
            spokenName: viewModel.spokenRatesToggle,
            isOn: viewModel.showsRates,
            onSelect: toggleRates)
    }
}

#Preview {
    AnalyticsView(viewModel: AnalyticsViewModel(gateway: UnavailableConnectedInsightsGateway()))
}
