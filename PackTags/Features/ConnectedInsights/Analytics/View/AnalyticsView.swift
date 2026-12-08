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

    private enum Constants {
        static let headerVerticalSpacing: CGFloat = 5
        static let scrollViewVerticalSpacing: CGFloat = 20
        static let scrollBottomMargin: CGFloat = 32
        static let scrollTopFadeHeight: CGFloat = 16
        static let barGradientColors: [Color] = [.brandAccentDeep, .brandAccentLight]
        static let metricSelectorSpacing: CGFloat = 0
        static let metricSegmentVerticalPadding: CGFloat = 2
        static let headerAvatarSpacing: CGFloat = 12
        static let avatarDiameter: CGFloat = 46
        static let captionToInfoSpacing: CGFloat = 2
        static let infoWellSpacing: CGFloat = 10
        static let infoWellPadding: CGFloat = 16
        static let infoWellCornerRadius: CGFloat = 14
        static let valuesRatesSegmentHorizontalPadding: CGFloat = 2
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

            VStack {
                header

                Spacer()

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
                    scrollView
                }

                Spacer()
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .task {
            await viewModel.load()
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
        .padding()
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

    var infoWell: some View {
        ZStack(alignment: .topLeading) {
            ForEach(viewModel.infoInEveryState) { info in
                infoContent(info).hidden()
            }
            infoContent(viewModel.info)
        }
        .padding(Constants.infoWellPadding)
        .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: Constants.infoWellCornerRadius))
        .accessibilityElement(children: .combine)
    }

    func infoContent(_ info: AnalyticsInfo) -> some View {
        VStack(alignment: .leading, spacing: Constants.infoWellSpacing) {
            Label(info.title, systemImage: "info.circle")
                .font(.footnote.weight(.semibold))
                .foregroundColor(.brandAccent)
            FormulaView(parts: info.formulaParts)
            Text(info.message)
                .font(.footnote)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Body content
private extension AnalyticsView {
    var scrollView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: Constants.scrollViewVerticalSpacing) {
                metricSelector
                captionRow
                infoWell
                performanceChart
            }
            .padding()

            OverviewGridView(items: viewModel.overviewItems)
                .padding(.bottom, Constants.scrollBottomMargin)
        }
        .mask { scrollFadingAtTheTop }
    }

    var scrollFadingAtTheTop: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                .frame(height: Constants.scrollTopFadeHeight)
            Rectangle()
        }
    }

    var captionRow: some View {
        HStack(spacing: Constants.captionToInfoSpacing) {
            Text(viewModel.metricCaption)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            valuesRatesPill
        }
    }

    @ViewBuilder
    var performanceChart: some View {
        switch viewModel.performanceChart {
        case .singlePostCircle:
            MonoCircleView(monoCircleValue: viewModel.averageRate, isRate: viewModel.showsRates)
            Spacer()
        case .gaugeWithPostBars:
            HeroGaugeView(
                fillFraction: viewModel.gaugeFillFraction,
                averageFraction: viewModel.gaugeAverageFraction,
                valueText: viewModel.gaugeValueText,
                title: viewModel.gaugeTitle,
                comparisonText: viewModel.gaugeComparisonText,
                averageText: viewModel.gaugeAverageText,
                direction: viewModel.gaugeComparison.direction)
            PostBarsView(
                posts: viewModel.barChartData,
                selectedPostId: viewModel.selectedPostId,
                averageBarHeight: viewModel.averageBarHeight,
                colors: Constants.barGradientColors,
                caption: viewModel.selectedPostCaption,
                onSelect: { viewModel.selectPost(id: $0) })
        case nil:
            EmptyView()
        }
    }
}

// MARK: - Values / Rates pill
private extension AnalyticsView {
    var valuesRatesPill: some View {
        HStack(spacing: Constants.metricSelectorSpacing) {
            valuesRatesSegment(isValues: true)
            valuesRatesSegment(isValues: false)
        }
    }

    func valuesRatesSegment(isValues: Bool) -> some View {
        let isSelected = viewModel.rawInsights == isValues
        let selection = Binding(get: { isSelected }, set: { _ in pickMode(values: isValues) })
        return Toggle(isOn: selection) {
            let title = isValues ? Strings.values : Strings.rates
            Text(title)
                .fontWeight(.bold)
                .hidden()
                .overlay {
                    Text(title)
                        .fontWeight(isSelected ? .bold : .regular)
                        .foregroundColor(isSelected ? .brandAccent : Color(UIColor.secondaryLabel))
                }
                .font(.footnote)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, Constants.valuesRatesSegmentHorizontalPadding)
        }
        .toggleStyle(NeumorphicToggleStyle())
    }
}

// MARK: - Metric selector
private extension AnalyticsView {
    func metricSegment(_ metric: AnalyticsMetric) -> some View {
        let isSelected = viewModel.metric == metric
        let selection = Binding(get: { isSelected }, set: { _ in pickMetric(metric) })
        return Toggle(isOn: selection) {
            Text(viewModel.metricLabel(metric))
                .font(.subheadline)
                .fontWeight(isSelected ? .bold : .regular)
                .foregroundColor(isSelected ? .brandAccent : Color(UIColor.secondaryLabel))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Constants.metricSegmentVerticalPadding)
        }
        .toggleStyle(NeumorphicToggleStyle())
    }

    var metricSelectorLayoutAvoidingLabelClipping: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Constants.metricSelectorSpacing))
            : AnyLayout(HStackLayout(spacing: Constants.metricSelectorSpacing))
    }

    var metricSelector: some View {
        metricSelectorLayoutAvoidingLabelClipping {
            ForEach(AnalyticsMetric.allCases, id: \.self) { metric in
                metricSegment(metric)
            }
        }
    }
}

#Preview {
    AnalyticsView(viewModel: AnalyticsViewModel(gateway: UnavailableConnectedInsightsGateway()))
}
