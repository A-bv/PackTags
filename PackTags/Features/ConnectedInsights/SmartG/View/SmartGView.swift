import SwiftUI
import ConnectedInsights
import NeumorphicSwiftUI

struct SmartGView: View {
    private enum Strings {
        static let loadError = "Couldn't load hashtags.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 20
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
                    if !smartGViewModel.recentSearches.rows.isEmpty {
                        RecentSearchesView(
                            rows: smartGViewModel.recentSearches.rows,
                            onSearchAgain: searchAgain)
                    }
                    searchOutcome
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            }
        }
        .task {
            await smartGViewModel.loadDefaultFeed()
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
        } else {
            resultsScrollingOnlyWhenTheyDoNotFit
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
                analyzedPostsText: smartGViewModel.analyzedPostsText,
                copyButtonTitle: smartGViewModel.copyButtonTitle,
                copyButtonTitlesInEveryState: smartGViewModel.copyButtonTitlesInEveryState,
                canCopy: smartGViewModel.canCopyHashtags,
                onToggle: toggle,
                onCopy: copyHashtags)
            if !smartGViewModel.topPostFacts.isEmpty {
                TopPostsSummaryView(facts: smartGViewModel.topPostFacts)
            }
            if !smartGViewModel.postCards.isEmpty {
                StoryCardCarouselView(cards: smartGViewModel.postCards)
            }
        }
        .padding(.bottom, SmartGLayout.bottomMargin)
    }

    private func toggle(_ hashtag: CloudHashtag) {
        smartGViewModel.toggleSelection(ofHashtagNamed: hashtag.name)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func copyHashtags() {
        smartGViewModel.copyHashtags()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func searchAgain(_ row: RecentSearchRow) {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        Task { await smartGViewModel.searchAgain(row.title) }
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
            context: PersistenceController(modelName: "SmartTags", inMemory: true).viewContext)))
}
