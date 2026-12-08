import SwiftUI

struct CopyHashtagsButton: View {
    private enum Strings {
        static let copied = "Copied".localized()
    }

    private enum Constants {
        static let labelHorizontalPadding: CGFloat = 20
        static let labelVerticalPadding: CGFloat = 8
        static let copiedConfirmationDuration: Duration = .seconds(1.5)
    }

    let title: String
    let titlesInEveryState: [String]
    let canCopy: Bool
    let onCopy: () -> Void

    @State private var showsCopiedConfirmation = false

    var body: some View {
        Button(action: copyAndConfirm) {
            labelKeepingOneSize
        }
        .buttonStyle(CopyButtonStyle())
        .disabled(!canCopy && !showsCopiedConfirmation)
        .frame(maxWidth: .infinity)
    }
}

private extension CopyHashtagsButton {
    var labelKeepingOneSize: some View {
        ZStack {
            ForEach(Array(titlesInEveryState.enumerated()), id: \.offset) { _, title in
                label(title, systemImage: "doc.on.doc", color: .brandAccent).hidden()
            }
            label(Strings.copied, systemImage: "checkmark", color: .brandAccent).hidden()
            visibleLabel
        }
        .padding(.horizontal, Constants.labelHorizontalPadding)
        .padding(.vertical, Constants.labelVerticalPadding)
    }

    var visibleLabel: some View {
        label(visibleTitle, systemImage: visibleSymbol, color: canCopy ? .brandAccent : .secondary)
    }

    var visibleTitle: String {
        showsCopiedConfirmation ? Strings.copied : title
    }

    var visibleSymbol: String {
        if showsCopiedConfirmation { return "checkmark" }
        return canCopy ? "doc.on.doc" : "hand.tap"
    }

    func label(_ title: String, systemImage: String, color: Color) -> some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
            .foregroundColor(color)
    }

    func copyAndConfirm() {
        onCopy()
        showsCopiedConfirmation = true
        Task {
            try? await Task.sleep(for: Constants.copiedConfirmationDuration)
            showsCopiedConfirmation = false
        }
    }
}

#Preview {
    CopyHashtagsButton(
        title: "Copy 3 hashtags",
        titlesInEveryState: ["Choose hashtags", "Copy 1 hashtag", "Copy 3 hashtags"],
        canCopy: true,
        onCopy: {})
    .padding()
    .background(Color.bgFillColor)
}
