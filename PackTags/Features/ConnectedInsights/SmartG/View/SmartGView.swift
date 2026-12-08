import SwiftUI
import NeumorphicSwiftUI

struct SmartGView: View {
    private enum Strings {
        static let loadError = "Couldn't load hashtags.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 20
        static let pinnedButtonVerticalPadding: CGFloat = 12
    }

    @State var smartGViewModel: SmartGViewModel
    @State private var monitor: NetworkMonitor

    init(viewModel: SmartGViewModel, monitor: NetworkMonitor = NetworkMonitor()) {
        _smartGViewModel = State(initialValue: viewModel)
        _monitor = State(initialValue: monitor)
    }

    var body: some View {
        ZStack {
            Color.bgFillColor.ignoresSafeArea()
            if !monitor.isConnected {
                OfflineView()
            } else {
                VStack(spacing: Constants.sectionSpacing) {
                    SmartGHeaderView()
                    InteractionBarView(smartGViewModel: smartGViewModel)
                    searchOutcome
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            }
        }
        .onAppear {
            smartGViewModel.loadRecentSearches()
        }
    }

    @ViewBuilder
    private var searchOutcome: some View {
        if smartGViewModel.loading {
            LoadingView(loading: .constant(true))
                .opacity(0.8)
                .frame(maxHeight: .infinity)
        } else if smartGViewModel.couldNotReachInstagram {
            connectionFailureRetryView
                .frame(maxHeight: .infinity)
        } else if smartGViewModel.hasNoResults {
            SmartGErrorStateView()
                .frame(maxHeight: .infinity)
        } else if smartGViewModel.showsExplainer {
            SmartGExplainerView()
        } else {
            resultsScrollingOnlyWhenTheyDoNotFit
                .frame(maxHeight: .infinity, alignment: .top)
                .safeAreaInset(edge: .bottom, spacing: 0) { pinnedCopyButton }
        }
    }

    private var resultsScrollingOnlyWhenTheyDoNotFit: some View {
        ViewThatFits(in: .vertical) {
            results
            ScrollView {
                results
            }
        }
        .ignoresSafeArea(.keyboard)
    }

    private var results: some View {
        VStack(spacing: Constants.sectionSpacing) {
            TopHashtagsView(
                hashtags: smartGViewModel.cloudHashtags,
                title: smartGViewModel.poolTitle,
                onToggle: toggle)
            if let formatTip = smartGViewModel.formatTip {
                FormatTipView(tip: formatTip)
            }
            if !smartGViewModel.postCards.isEmpty {
                StoryCardCarouselView(cards: smartGViewModel.postCards)
            }
        }
        .padding(.bottom, SmartGLayout.bottomMargin)
    }

    private var pinnedCopyButton: some View {
        CopyHashtagsButton(
            title: smartGViewModel.copyButtonTitle,
            titlesInEveryState: smartGViewModel.copyButtonTitlesInEveryState,
            canCopy: smartGViewModel.canCopyHashtags,
            onCopy: copyHashtags)
        .padding(.horizontal, SmartGLayout.screenMargin)
        .padding(.vertical, Constants.pinnedButtonVerticalPadding)
        .background(Color.bgFillColor)
    }

    private func toggle(_ hashtag: CloudHashtag) {
        smartGViewModel.toggleSelection(ofHashtagNamed: hashtag.name)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func copyHashtags() {
        smartGViewModel.copyHashtags()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private var connectionFailureRetryView: some View {
        VStack(spacing: 16) {
            Text(Strings.loadError)
                .multilineTextAlignment(.center)
                .foregroundColor(Color(UIColor.label))
            Button {
                Task { await smartGViewModel.retry() }
            } label: {
                Text(Strings.retry)
                    .foregroundColor(.brandAccent)
            }
            .buttonStyle(NeumorphicButtonStyle())
        }
        .padding()
    }
}

#Preview {
    SmartGView(viewModel: SmartGViewModel(
        gateway: UnavailableConnectedInsightsGateway(),
        hashtagRepository: CoreDataHashtagRepository(
            context: PersistenceController(modelName: "SmartTags", inMemory: true).viewContext),
            clipboard: UIPasteboard.general))
}
