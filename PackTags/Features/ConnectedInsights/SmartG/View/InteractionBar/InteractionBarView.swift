import SwiftUI
import NeumorphicSwiftUI

struct InteractionBarView: View {
    @Bindable var smartGViewModel: SmartGViewModel

    @FocusState private var showKeyBoard: Bool
    @State private var showingSavedHashtags = false

    private enum Constants {
        static let textFieldCornerRadius: CGFloat = 15
        static let textFieldIconSpacing: CGFloat = 8
        static let textFieldHorizontalPadding: CGFloat = 14
        static let textFieldVerticalPadding: CGFloat = 12
        static let largestTextSizeKeepingPlaceholderReadable = DynamicTypeSize.accessibility2
    }

    private enum Strings {
        static let enterHashtagPlaceholder = "Enter a hashtag".localized()
        static let savedHashtags = "Saved Hashtags".localized()
    }

    var body: some View {
        HStack(spacing: 12) {
            textField
            savedHashtagsButton
        }
        .padding(.horizontal)
        .dynamicTypeSize(...Constants.largestTextSizeKeepingPlaceholderReadable)
    }
}

private extension InteractionBarView {
    var textField: some View {
        HStack(spacing: Constants.textFieldIconSpacing) {
            Image(systemName: "number")
                .foregroundColor(.brandAccent)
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
        .padding(.horizontal, Constants.textFieldHorizontalPadding)
        .padding(.vertical, Constants.textFieldVerticalPadding)
        .frame(maxWidth: .infinity)
        .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: Constants.textFieldCornerRadius))
    }

    var savedHashtagsButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            showingSavedHashtags = true
        } label: {
            Image(systemName: "bookmark")
                .foregroundColor(.brandAccent)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .accessibilityLabel(Text(Strings.savedHashtags))
        .popover(isPresented: $showingSavedHashtags) {
            SmartGSavedTagsView(
                isPresented: $showingSavedHashtags,
                viewModel: smartGViewModel.makeSavedHashtagsViewModel())
        }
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
                context: PersistenceController(modelName: "SmartTags", inMemory: true).viewContext)))
    .padding()
}
