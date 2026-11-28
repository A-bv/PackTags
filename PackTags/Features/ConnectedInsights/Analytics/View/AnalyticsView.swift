import SwiftUI
import InstagramGraph
import NeumorphicSwiftUI

struct AnalyticsView: View {

    private enum Strings {
        static let analyticsTitle = "Analytics".localized()
        static let ok = "Ok".localized()
        static let closeAnalytics = "Close analytics".localized()
        static let loadError = "Couldn't load analytics.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
        static let values = "Values".localized()
        static let rates = "Rates".localized()
    }

    private enum Constants {
        static let headerVerticalSpacing: CGFloat = 5
        static let scrollViewVerticalSpacing: CGFloat = 14
        static let smallScreenWidthLimit: CGFloat = 375 // iPhone 13 mini / SE
        static let graphSectionHorizontalPadding: CGFloat = 17.5
        static let barGradientColors: [Color] = [.brandAccentDeep, .brandAccentLight]
        static let metricSelectorSpacing: CGFloat = 6
        static let metricSelectorPadding: CGFloat = 6
        static let metricSelectorCornerRadius: CGFloat = 16
        static let metricSegmentVerticalPadding: CGFloat = 10
        static let metricSegmentCornerRadius: CGFloat = 12
        static let headerAvatarSpacing: CGFloat = 12
        static let avatarDiameter: CGFloat = 46
        static let closeButtonDiameter: CGFloat = 40
        static let captionToInfoSpacing: CGFloat = 2
        static let valuesRatesPillPadding: CGFloat = 5
        static let valuesRatesPillCornerRadius: CGFloat = 12
        static let valuesRatesSegmentVerticalPadding: CGFloat = 6
        static let valuesRatesSegmentHorizontalPadding: CGFloat = 9
        static let valuesRatesSegmentCornerRadius: CGFloat = 9
    }

    @State var viewModel: AnalyticsViewModel
    @State private var showingAlert = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var monitor: NetworkMonitor

    init(gateway: any ConnectedInsightsGatewayProtocol, monitor: NetworkMonitor = NetworkMonitor()) {
        _viewModel = State(initialValue: AnalyticsViewModel(gateway: gateway))
        _monitor = State(initialValue: monitor)
    }

    var body: some View {
        GeometryReader { geometry in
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
                        scrollView(graphPadding: graphPadding(forWidth: geometry.size.width))
                    }

                    Spacer()
                }
            }
        }
        .task {
            await viewModel.load()
        }
    }

    private func graphPadding(forWidth width: CGFloat) -> CGFloat {
        width < Constants.smallScreenWidthLimit ? 0 : Constants.graphSectionHorizontalPadding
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

// MARK: - User actions (haptics here, state changes in the view model)
private extension AnalyticsView {
    func pickMetric(_ metric: AnalyticsMetric) {
        if viewModel.selectMetric(metric) {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }

    func pickMode(values: Bool) {
        if viewModel.showValues(values) {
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
        Button {
            viewModel.reset()
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.body.weight(.semibold))
                .foregroundColor(.secondary)
                .frame(width: Constants.closeButtonDiameter, height: Constants.closeButtonDiameter)
                .background(Circle().fill(Color.statsFillColor).neumorphicShadow())
        }
        .accessibilityLabel(Text(Strings.closeAnalytics))
    }

    var infoButton: some View {
        Button {
            showingAlert = true
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        } label: {
            Image(systemName: "info.circle")
                .frame(minWidth: 44, minHeight: 44)
        }
        .accessibilityLabel(Text(viewModel.infoTitle))
        .alert(isPresented: $showingAlert) {
            Alert(
                title: Text(viewModel.infoTitle),
                message: Text(viewModel.infoMessage),
                dismissButton: .default(Text(Strings.ok)))
        }
    }
}

// MARK: - Body content
private extension AnalyticsView {
    func scrollView(graphPadding: CGFloat) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: Constants.scrollViewVerticalSpacing) {
                metricSelector
                captionRow
                gaugeAndBars
            }
            .padding()
            .padding(
                EdgeInsets(
                    top: 0,
                    leading: graphPadding,
                    bottom: 0,
                    trailing: graphPadding))

            OverviewGridView(items: viewModel.overviewItems)
        }
    }

    var captionRow: some View {
        HStack(spacing: Constants.captionToInfoSpacing) {
            Text(viewModel.metricCaption)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .layoutPriority(1)
            infoButton
            Spacer(minLength: 0)
            valuesRatesPill
        }
    }

    @ViewBuilder
    var gaugeAndBars: some View {
        if let postCount = viewModel.transformedProfile?.postsCount {
            if postCount == 1 {
                MonoCircleView(
                    monoCircleValue: viewModel.averageRate,
                    isRate: !viewModel.rawInsights)
                Spacer()
            } else {
                HeroGaugeView(
                    value: viewModel.selectedRate,
                    average: viewModel.averageRate,
                    maxValue: viewModel.maxRate,
                    metricTitle: viewModel.metricLabel(viewModel.metric),
                    isRate: !viewModel.rawInsights,
                    comparison: viewModel.gaugeComparison)
                PostBarsView(
                    posts: viewModel.barChartData,
                    selectedPostId: viewModel.selectedPostId,
                    averageRate: viewModel.averageRate,
                    maxRate: viewModel.maxRate,
                    colors: Constants.barGradientColors,
                    caption: viewModel.selectedPostCaption,
                    onSelect: { viewModel.selectPost(id: $0) })
            }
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
        .padding(Constants.valuesRatesPillPadding)
        .neumorphicInnerShadow(
            in: RoundedRectangle(cornerRadius: Constants.valuesRatesPillCornerRadius))
    }

    @ViewBuilder
    func valuesRatesSegment(isValues: Bool) -> some View {
        let isSelected = viewModel.rawInsights == isValues
        Button { pickMode(values: isValues) } label: {
            Text(isValues ? Strings.values : Strings.rates)
                .font(.caption)
                .fontWeight(isSelected ? .bold : .regular)
                .foregroundColor(isSelected ? .brandAccent : Color(UIColor.secondaryLabel))
                .lineLimit(1)
                .fixedSize()
                .padding(.vertical, Constants.valuesRatesSegmentVerticalPadding)
                .padding(.horizontal, Constants.valuesRatesSegmentHorizontalPadding)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Constants.valuesRatesSegmentCornerRadius)
                            .fill(Color.statsFillColor)
                            .neumorphicShadow()
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - Metric selector
private extension AnalyticsView {
    @ViewBuilder
    func metricSegment(_ metric: AnalyticsMetric) -> some View {
        let isSelected = viewModel.metric == metric
        Button { pickMetric(metric) } label: {
            Text(viewModel.metricLabel(metric))
                .font(.subheadline)
                .fontWeight(isSelected ? .bold : .regular)
                .foregroundColor(isSelected ? .brandAccent : Color(UIColor.secondaryLabel))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Constants.metricSegmentVerticalPadding)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Constants.metricSegmentCornerRadius)
                            .fill(Color.statsFillColor)
                            .neumorphicShadow()
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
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
        .padding(Constants.metricSelectorPadding)
        .neumorphicInnerShadow(
            in: RoundedRectangle(cornerRadius: Constants.metricSelectorCornerRadius))
    }
}

#Preview {
    AnalyticsView(gateway: UnavailableConnectedInsightsGateway())
}
