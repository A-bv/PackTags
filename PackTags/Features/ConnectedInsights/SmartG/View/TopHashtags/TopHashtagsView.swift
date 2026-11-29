import SwiftUI
import NeumorphicSwiftUI

struct TopHashtagsView: View {
    private enum Strings {
        static let title = "Top hashtags".localized()
        static let pickToCopy = "Tap hashtags to pick the ones to copy".localized()
        static let copied = "Copied".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 12
        static let wellCornerRadius: CGFloat = 22
        static let wellPadding: CGFloat = 18
        static let tagSpacing: CGFloat = 12
        static let rowSpacing: CGFloat = 12
        static let copyButtonVerticalPadding: CGFloat = 12
        static let copiedConfirmationDuration: Duration = .seconds(1.5)
    }

    let hashtags: [CloudHashtag]
    let analyzedPostsText: String
    let copyButtonTitle: String
    let canCopy: Bool
    let onToggle: (CloudHashtag) -> Void
    let onCopy: () -> Void

    @State private var showsCopiedConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
            header
            cloudWell
            Text(Strings.pickToCopy)
                .font(.caption)
                .foregroundColor(.secondary)
            copyButton
        }
        .padding(.horizontal)
    }
}

private extension TopHashtagsView {
    var header: some View {
        HStack {
            Text(Strings.title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(Color(UIColor.label))
            Spacer()
            Text(analyzedPostsText)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    var cloudWell: some View {
        TagCloudLayout(spacing: Constants.tagSpacing, rowSpacing: Constants.rowSpacing) {
            ForEach(hashtags, id: \.name) { hashtag in
                let seed = TagSeed(hashtag: hashtag.name)
                FloatingTagView(hashtag: hashtag, seed: seed, onTap: { onToggle(hashtag) })
                    .layoutValue(key: TagSeedKey.self, value: seed)
            }
        }
        .padding(Constants.wellPadding)
        .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius))
    }

    var copyButton: some View {
        Button(action: copyAndConfirm) {
            Label(
                showsCopiedConfirmation ? Strings.copied : copyButtonTitle,
                systemImage: showsCopiedConfirmation ? "checkmark" : "doc.on.doc")
                .font(.headline)
                .foregroundColor(.brandAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Constants.copyButtonVerticalPadding)
                .background(Capsule().fill(Color.statsFillColor).neumorphicShadow())
        }
        .buttonStyle(.plain)
        .disabled(!canCopy)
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
    TopHashtagsView(
        hashtags: [("#travel", 10, TagProminence.high), ("#wanderlust", 6, .medium), ("#nature", 3, .low)]
            .map { CloudHashtag(name: $0.0, postCount: $0.1, prominence: $0.2, isSelected: false, accessibilityLabel: $0.0) },
        analyzedPostsText: "10 posts",
        copyButtonTitle: "Copy 3 hashtags",
        canCopy: true,
        onToggle: { _ in },
        onCopy: {})
    .padding(.vertical)
    .background(Color.bgFillColor)
}
