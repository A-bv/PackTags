import SwiftUI
import NeumorphicSwiftUI

struct InteractionBarView: View {
    @Bindable var smartGViewModel: SmartGViewModel

    @FocusState private var showKeyBoard: Bool
    @State private var showingCopiedAlert = false
    @State private var showingSavedHashtags = false

    private enum Constants {
        static let textFieldCornerRadius: CGFloat = 15
        static let textFieldIconSpacing: CGFloat = 8
        static let textFieldHorizontalPadding: CGFloat = 14
        static let textFieldVerticalPadding: CGFloat = 12
        static let largestTextSizeKeepingPlaceholderReadable = DynamicTypeSize.accessibility2
    }

    private enum Strings {
        static let popoverTitle = "Top 10 hashtags copied!".localized()
        static let popoverMessage =
            "The most used hashtags of the page were copied into the clipboard.".localized()
        static let popoverDismissButton = "Ok".localized()
        static let enterHashtagPlaceholder = "Enter a hashtag".localized()
        static let copyTopHashtags = "Copy top hashtags".localized()
        static let savedHashtags = "Saved Hashtags".localized()
    }

    var body: some View {
        HStack(spacing: 12) {
            textField
            copyTopHashtagsButton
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

    var copyTopHashtagsButton: some View {
        Button {
            copyTopHashtags()
        } label: {
            Image(systemName: "doc.on.doc")
                .foregroundColor(.brandAccent)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .disabled(!smartGViewModel.canCopyTopHashtags)
        .accessibilityLabel(Text(Strings.copyTopHashtags))
        .alert(isPresented: $showingCopiedAlert) {
            Alert(
                title: Text(Strings.popoverTitle),
                message: Text(Strings.popoverMessage),
                dismissButton: .default(Text(Strings.popoverDismissButton)))
        }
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

    func copyTopHashtags() {
        smartGViewModel.copyTopHashtags()
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        showingCopiedAlert = true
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
