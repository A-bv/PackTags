import SwiftUI
import NeumorphicSwiftUI

struct CopyHashtagsButton: View {
    private enum Strings {
        static let copied = "Copied".localized()
    }

    private enum Constants {
        static let captionSpacing: CGFloat = 10
        static let copiedConfirmationDuration: Duration = .seconds(1.5)
    }

    let title: String
    let titlesInEveryState: [String]
    let canCopy: Bool
    let onCopy: () -> Void

    @State private var showsCopiedConfirmation = false

    var body: some View {
        VStack(spacing: Constants.captionSpacing) {
            Button(action: copyAndConfirm) {
                RoundActionIcon(systemName: visibleSymbol, isEnabled: canCopy || showsCopiedConfirmation)
            }
            .buttonStyle(RoundActionButtonStyle())
            .neumorphicMetrics(.roundActionButton)
            .disabled(!canCopy && !showsCopiedConfirmation)
            .accessibilityLabel(visibleTitle)
            captionKeepingOneSize
                .accessibilityHidden(true)
        }
    }
}

private extension CopyHashtagsButton {
    var captionKeepingOneSize: some View {
        ZStack {
            ForEach(Array((titlesInEveryState + [Strings.copied]).enumerated()), id: \.offset) { _, title in
                RoundActionCaption(text: title).hidden()
            }
            RoundActionCaption(text: visibleTitle)
        }
    }

    var visibleTitle: String {
        showsCopiedConfirmation ? Strings.copied : title
    }

    var visibleSymbol: String {
        if showsCopiedConfirmation { return "checkmark" }
        return canCopy ? "doc.on.doc" : "hand.tap"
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
