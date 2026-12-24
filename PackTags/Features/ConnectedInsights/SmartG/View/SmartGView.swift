import SwiftUI
import NeumorphicSwiftUI

struct SmartGView: View {
    private enum Strings {
        static let loadError = "Couldn't load hashtags.\nCheck your connection and try again.".localized()
        static let retry = "Retry".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 24
        static let actionButtonSpacing: CGFloat = 48
        static let saveConfirmationDuration: Duration = .seconds(2)
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
                searchScreen
            }
        }
        .onChange(of: smartGViewModel.saveConfirmation) { _, confirmation in announce(confirmation) }
        .onChange(of: smartGViewModel.loading) { announce(smartGViewModel.spokenSearchState) }
        .onAppear {
            smartGViewModel.loadRecentSearches()
            smartGViewModel.loadThemes()
        }
    }

    private func announce(_ text: String?) {
        guard let text else { return }
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }

    @ViewBuilder
    private var searchScreen: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ScrollView { searchSections }
        } else {
            searchSections
        }
    }

    private var searchSections: some View {
        VStack(spacing: Constants.sectionSpacing) {
            SmartGHeaderView()
            InteractionBarView(smartGViewModel: smartGViewModel)
            searchOutcome
        }
    }

    @ViewBuilder
    private var searchOutcome: some View {
        if smartGViewModel.couldNotReachInstagram {
            connectionFailureRetryView
                .frame(maxHeight: .infinity)
        } else if smartGViewModel.hasNoResults {
            SmartGErrorStateView()
                .frame(maxHeight: .infinity)
        } else {
            hashtagPool
        }
    }

    private var hashtagPool: some View {
        VStack(spacing: Constants.sectionSpacing) {
            TopHashtagsView(
                hashtags: smartGViewModel.cloudHashtags,
                title: smartGViewModel.poolTitle,
                onToggle: toggle,
                placeholder: { poolPlaceholder })
            formatTipLine
            actionButtons
        }
        .padding(.bottom, SmartGLayout.bottomMargin)
        .ignoresSafeArea(.keyboard)
    }

    @ViewBuilder
    private var poolPlaceholder: some View {
        if smartGViewModel.loading {
            LoadingView(loading: .constant(true))
                .opacity(0.8)
        } else {
            SmartGExplainerView()
        }
    }

    private var formatTipLine: some View {
        ZStack {
            FormatTipView(tip: smartGViewModel.formatTip ?? .lineKeeper)
                .opacity(smartGViewModel.formatTip == nil || smartGViewModel.saveConfirmation != nil ? 0 : 1)
                .accessibilityHidden(smartGViewModel.formatTip == nil || smartGViewModel.saveConfirmation != nil)
            saveConfirmation
        }
        .animation(.easeInOut, value: smartGViewModel.saveConfirmation)
    }

    private var actionLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Constants.sectionSpacing))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Constants.actionButtonSpacing))
    }

    private var actionButtons: some View {
        actionLayout {
            CopyHashtagsButton(
                title: smartGViewModel.copyButtonTitle,
                titlesInEveryState: smartGViewModel.copyButtonTitlesInEveryState,
                canCopy: smartGViewModel.canCopyHashtags,
                onCopy: copyHashtags)
            SaveToThemeMenu(
                newThemeTitle: smartGViewModel.newThemeTitle,
                themes: smartGViewModel.themes,
                title: smartGViewModel.title(of:),
                canSave: smartGViewModel.canCopyHashtags,
                onSaveInNewTheme: saveSelectionInNewTheme,
                onSave: saveSelection(to:))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, SmartGLayout.screenMargin)
        .task(id: smartGViewModel.saveConfirmation) { await clearSaveConfirmationAfterAWhile() }
    }

    @ViewBuilder
    private var saveConfirmation: some View {
        if let confirmation = smartGViewModel.saveConfirmation {
            Label(confirmation, systemImage: smartGViewModel.saveSymbolName)
                .font(.subheadline)
                .foregroundColor(.brandAccentForeground)
                .transition(.opacity)
        }
    }

    private func saveSelection(to theme: Theme) {
        smartGViewModel.saveSelection(to: theme)
        playSaveHaptic()
    }

    private func saveSelectionInNewTheme() {
        smartGViewModel.saveSelectionInNewTheme()
        playSaveHaptic()
    }

    private func playSaveHaptic() {
        UINotificationFeedbackGenerator().notificationOccurred(smartGViewModel.saveFailed ? .error : .success)
    }

    private func clearSaveConfirmationAfterAWhile() async {
        guard smartGViewModel.saveConfirmation != nil else { return }
        try? await Task.sleep(for: Constants.saveConfirmationDuration)
        guard !Task.isCancelled else { return }
        smartGViewModel.clearSaveConfirmation()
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
                    .foregroundColor(.brandAccentForeground)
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
            clipboard: UIPasteboard.general,
            themeRepository: CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)))
}
