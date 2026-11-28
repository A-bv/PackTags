import SwiftUI
import InstagramGraph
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
                    } else if smartGViewModel.isErrorState {
                        failureRetryView
                    } else if smartGViewModel.hasNoResults {
                        SmartGErrorStateView()
                    } else {
                        ScrollView {
                            VStack {
                                TopHashtagsView(
                                    hashtags: smartGViewModel.topHashtags,
                                    postsSummary: SmartGViewModel.postCountText(smartGViewModel.analyzedPostCount),
                                    postCountText: SmartGViewModel.postCountText,
                                    onCopy: copy)
                                StoryCardCarouselView(cards: smartGViewModel.postCards)
                                    .padding(.vertical)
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

    private func copy(_ hashtag: RankedHashtag) {
        smartGViewModel.copy(hashtag)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// Shown when a search throws (network / server / timeout): a clear message plus a
    /// retry that replays the last search — distinct from `SmartGErrorStateView`, which
    /// handles a successful search that simply found nothing.
    private var failureRetryView: some View {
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
