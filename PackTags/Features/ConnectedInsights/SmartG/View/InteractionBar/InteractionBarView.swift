import SwiftUI
import NeumorphicSwiftUI

struct InteractionBarView: View {
    @Bindable var smartGViewModel: SmartGViewModel

    @FocusState private var showKeyBoard: Bool
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    private enum Constants {
        static let clearButtonDiameter: CGFloat = 44
        static let clearButtonOverhang: CGFloat = -10
        static let smallestFieldHeight: CGFloat = 54
        static let textFieldIconSpacing: CGFloat = 8
        static let textFieldHorizontalPadding: CGFloat = 16
        static let textFieldVerticalPadding: CGFloat = 4
        static let largestSizeKeepingPlaceholderReadable = DynamicTypeSize.accessibility2
        static let quotaInset: CGFloat = 4
        static let quotaSpacing: CGFloat = 8
    }

    private enum Strings {
        static let enterHashtagPlaceholder = "Enter a hashtag".localized()
        static let clear = "Clear the hashtag".localized()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.quotaSpacing) {
            textField
            if isVoiceOverOn {
                spokenRecentSearches
            } else {
                quotaOrRecentSearches
            }
        }
        .padding(.horizontal, SmartGLayout.screenMargin)
    }
}

private extension InteractionBarView {
    var textField: some View {
        HStack(spacing: Constants.textFieldIconSpacing) {
            Image(systemName: "number")
                .foregroundColor(.brandAccentForeground)
                .accessibilityHidden(true)
            TextField(
                Strings.enterHashtagPlaceholder,
                text: $smartGViewModel.hashtagEntry,
                prompt: Text(Strings.enterHashtagPlaceholder).foregroundColor(.secondaryText))
                .foregroundColor(.titleText)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .submitLabel(.search)
                .focused($showKeyBoard)
                .onSubmit {
                    search()
                }
                .accessibilityAddTraits(.isHeader)
            if !smartGViewModel.hashtagEntry.isEmpty {
                clearButton
            }
        }
        .font(.headline)
        .dynamicTypeSize(...Constants.largestSizeKeepingPlaceholderReadable)
        .padding(.horizontal, Constants.textFieldHorizontalPadding)
        .padding(.vertical, Constants.textFieldVerticalPadding)
        .frame(maxWidth: .infinity, minHeight: Constants.smallestFieldHeight)
        .neumorphicInnerShadow(in: Capsule())
        .neumorphicMetrics(.well)
    }

    var clearButton: some View {
        Button(action: clear) {
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(.secondaryText)
                .frame(width: Constants.clearButtonDiameter, height: Constants.clearButtonDiameter)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, Constants.clearButtonOverhang)
        .accessibilityLabel(Strings.clear)
    }

    var showsRecentSearches: Bool {
        showKeyBoard && !smartGViewModel.recentSearches.rows.isEmpty
    }

    var spokenRecentSearches: some View {
        VStack(alignment: .leading, spacing: Constants.quotaSpacing) {
            weeklyQuota
                .accessibilityLabel(smartGViewModel.recentSearches.spokenSectionTitle)
                .accessibilityAddTraits(.isHeader)
            if !smartGViewModel.recentSearches.rows.isEmpty {
                RecentSearchesView(rows: smartGViewModel.recentSearches.rows, onSearchAgain: searchAgain)
            }
        }
        .accessibilityElement(children: .contain)
    }

    var weeklyQuota: some View {
        Text(smartGViewModel.recentSearches.weeklyQuotaText)
            .font(.footnote.weight(.medium))
            .foregroundColor(.secondaryText)
            .padding(.leading, Constants.quotaInset)
    }

    var quotaOrRecentSearches: some View {
        ZStack(alignment: .leading) {
            weeklyQuota
                .opacity(showsRecentSearches ? 0 : 1)
                .accessibilityHidden(showsRecentSearches)
            RecentSearchesView(rows: smartGViewModel.recentSearches.rows, onSearchAgain: searchAgain)
                .opacity(showsRecentSearches ? 1 : 0)
                .allowsHitTesting(showsRecentSearches)
                .accessibilityHidden(!showsRecentSearches)
        }
        .animation(.easeInOut, value: showsRecentSearches)
    }

    func searchAgain(_ row: RecentSearchRow) {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        showKeyBoard = false
        Task { await smartGViewModel.searchAgain(row.title) }
    }

    func clear() {
        smartGViewModel.clearEntry()
        showKeyBoard = true
    }

    func search() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        showKeyBoard = false
        Task { await smartGViewModel.submitSearch() }
    }
}

#Preview {
    InteractionBarView(
        smartGViewModel: SmartGViewModel(
            gateway: UnavailableConnectedInsightsGateway(),
            hashtagRepository: CoreDataHashtagRepository(
                context: PersistenceController(modelName: "SmartTags", inMemory: true).viewContext),
            clipboard: UIPasteboard.general,
            themeRepository: CoreDataThemeRepository(context: PersistenceController(inMemory: true).viewContext)))
    .padding()
}
