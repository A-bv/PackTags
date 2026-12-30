import SwiftUI
import NeumorphicSwiftUI

struct SmartGView: View {
    private enum Constants {
        static let sectionSpacing: CGFloat = 16
        static let largestSectionSpacing: CGFloat = 36
        static let actionButtonSpacing: CGFloat = 48
        static let saveConfirmationDuration: Duration = .seconds(2)
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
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
        .onChange(of: smartGViewModel.savingToTheme.confirmation) { _, confirmation in announce(confirmation) }
        .onChange(of: smartGViewModel.loading) { announce(smartGViewModel.spokenSearchState) }
        .onChange(of: smartGViewModel.cloudHashtags.map(\.name)) { _, names in vibrateWhenTagsAppear(names) }
        .onAppear {
            smartGViewModel.loadRecentSearches()
            smartGViewModel.savingToTheme.loadThemes()
        }
    }

    private func vibrateWhenTagsAppear(_ names: [String]) {
        guard !names.isEmpty else { return }
        Haptics.tap()
    }

    private func announce(_ text: String?) {
        guard let text else { return }
        VoiceOver.announce(text)
    }

    private var isTooTallForTheScreen: Bool {
        dynamicTypeSize.isAccessibilitySize || verticalSizeClass == .compact
    }

    @ViewBuilder
    private var searchScreen: some View {
        if isTooTallForTheScreen {
            ScrollView { searchSections }
        } else {
            searchSections
        }
    }

    private var searchSections: some View {
        VStack(spacing: Constants.sectionSpacing) {
            VStack(spacing: ScreenLayout.gapInsideASection) {
                SmartGHeaderView()
                InteractionBarView(smartGViewModel: smartGViewModel)
            }
            searchOutcome
        }
    }

    @ViewBuilder
    private var searchOutcome: some View {
        if let failure = smartGViewModel.failure, let message = smartGViewModel.failureMessage {
            FailureView(
                message: message,
                recoveryTitle: failure.recoveryTitle,
                onRecover: smartGViewModel.recoverFromFailure)
                .frame(maxHeight: .infinity)
        } else if smartGViewModel.hasNoResults {
            SmartGErrorStateView()
                .frame(maxHeight: .infinity)
        } else {
            hashtagPool
        }
    }

    private var hashtagPool: some View {
        VStack(spacing: 0) {
            TopHashtagsView(
                hashtags: smartGViewModel.cloudHashtags,
                title: smartGViewModel.poolTitle,
                spokenSummary: smartGViewModel.spokenPool,
                scrollsWithTheScreen: isTooTallForTheScreen,
                onToggle: toggle,
                placeholder: { poolPlaceholder })
            VStack(spacing: 0) {
                sectionGap
                formatTipLine
                sectionGap
                actionButtons
            }
            .accessibilityElement(children: .contain)
        }
        .padding(.bottom, SmartGLayout.bottomMargin)
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea(.keyboard)
    }

    private var sectionGap: some View {
        Spacer(minLength: Constants.sectionSpacing)
            .frame(maxHeight: Constants.largestSectionSpacing)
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
                .opacity(smartGViewModel.formatTip == nil || smartGViewModel.savingToTheme.confirmation != nil ? 0 : 1)
                .accessibilityHidden(smartGViewModel.formatTip == nil || smartGViewModel.savingToTheme.confirmation != nil)
            saveConfirmation
        }
        .animation(.easeInOut, value: smartGViewModel.savingToTheme.confirmation)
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
            saveToThemeMenu
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, SmartGLayout.screenMargin)
        .task(id: smartGViewModel.savingToTheme.confirmation) { await clearSaveConfirmationAfterAWhile() }
    }

    private var saveToThemeMenu: some View {
        SaveToThemeMenu(
            newThemeTitle: smartGViewModel.newThemeTitle,
            themes: smartGViewModel.savingToTheme.themes,
            title: smartGViewModel.savingToTheme.title(of:),
            canSave: smartGViewModel.canCopyHashtags,
            onSaveInNewTheme: saveSelectionInNewTheme,
            onSave: saveSelection(to:))
    }

    @ViewBuilder
    private var saveConfirmation: some View {
        if let confirmation = smartGViewModel.savingToTheme.confirmation {
            Label(confirmation, systemImage: smartGViewModel.savingToTheme.symbolName)
                .font(.subheadline)
                .foregroundColor(.brandAccentForeground)
                .transition(.opacity)
        }
    }

    private func saveSelection(to theme: Theme) {
        smartGViewModel.saveSelection(to: theme)
    }

    private func saveSelectionInNewTheme() {
        smartGViewModel.saveSelectionInNewTheme()
    }

    private func clearSaveConfirmationAfterAWhile() async {
        guard smartGViewModel.savingToTheme.confirmation != nil else { return }
        try? await Task.sleep(for: Constants.saveConfirmationDuration)
        guard !Task.isCancelled else { return }
        smartGViewModel.savingToTheme.clearConfirmation()
    }

    private func toggle(_ hashtag: CloudHashtag) {
        smartGViewModel.toggleSelection(ofHashtagNamed: hashtag.name)
    }

    private func copyHashtags() {
        smartGViewModel.copyHashtags()
        Haptics.tapLightly()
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
