import SwiftUI
import ConnectedInsights
import NeumorphicSwiftUI

struct SmartGView: View {
    private enum Strings {
        static let loadError = "Couldn't load hashtags.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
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
                VStack {
                    SmartGHeaderView()
                    InteractionBarView(smartGViewModel: smartGViewModel)
                    Spacer()
                    if smartGViewModel.loading {
                        LoadingView(loading: .constant(true)).opacity(0.8)
                    } else if smartGViewModel.couldNotReachInstagram {
                        connectionFailureRetryView
                    } else if smartGViewModel.hasNoResults {
                        SmartGErrorStateView()
                    } else {
                        ScrollView {
                            VStack {
                                TopHashtagsView(
                                    hashtags: smartGViewModel.cloudHashtags,
                                    analyzedPostsText: smartGViewModel.analyzedPostsText,
                                    copyButtonTitle: smartGViewModel.copyButtonTitle,
                                    canCopy: smartGViewModel.canCopyHashtags,
                                    onToggle: toggle,
                                    onCopy: copyHashtags)
                                if !smartGViewModel.topPostFacts.isEmpty {
                                    TopPostsSummaryView(facts: smartGViewModel.topPostFacts)
                                        .padding(.top)
                                }
                                StoryCardCarouselView(cards: smartGViewModel.postCards)
                                    .padding(.vertical)
                                if !smartGViewModel.recentSearches.rows.isEmpty {
                                    RecentSearchesView(
                                        rows: smartGViewModel.recentSearches.rows,
                                        onSearchAgain: searchAgain)
                                }
                            }
                            .padding(.top)
                        }
                        .ignoresSafeArea(.keyboard)
                    }
                    Spacer()
                }
            }
        }
        .task {
            await smartGViewModel.loadDefaultFeed()
        }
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
