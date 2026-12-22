import SwiftUI
import NeumorphicSwiftUI

struct InteractionBarView: View {
    @Bindable var smartGViewModel: SmartGViewModel

    @FocusState private var showKeyBoard: Bool

    private enum Constants {
        static let textFieldCornerRadius: CGFloat = 15
        static let textFieldIconSpacing: CGFloat = 8
        static let textFieldHorizontalPadding: CGFloat = 14
        static let textFieldVerticalPadding: CGFloat = 12
        static let largestTextSizeKeepingPlaceholderReadable = DynamicTypeSize.accessibility2
        static let quotaSpacing: CGFloat = 12
    }

    private enum Strings {
        static let enterHashtagPlaceholder = "Enter a hashtag".localized()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.quotaSpacing) {
            textField
            quotaOrRecentSearches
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
            TextField(Strings.enterHashtagPlaceholder, text: $smartGViewModel.hashtagEntry)
                .foregroundColor(Color(UIColor.label))
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .submitLabel(.search)
                .focused($showKeyBoard)
                .onSubmit {
                    search()
                }
        }
        .font(.headline)
        .dynamicTypeSize(...Constants.largestTextSizeKeepingPlaceholderReadable)
        .padding(.horizontal, Constants.textFieldHorizontalPadding)
        .padding(.vertical, Constants.textFieldVerticalPadding)
        .frame(maxWidth: .infinity)
        .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: Constants.textFieldCornerRadius))
    }

    var showsRecentSearches: Bool {
        showKeyBoard && !smartGViewModel.recentSearches.rows.isEmpty
    }

    var quotaOrRecentSearches: some View {
        ZStack(alignment: .leading) {
            Text(smartGViewModel.recentSearches.weeklyQuotaText)
                .font(.caption)
                .foregroundColor(.secondaryText)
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
