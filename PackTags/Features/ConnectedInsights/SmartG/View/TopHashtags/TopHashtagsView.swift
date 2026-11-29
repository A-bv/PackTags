import SwiftUI
import NeumorphicSwiftUI

struct TopHashtagsView: View {
    private enum Strings {
        static let title = "Top hashtags".localized()
        static let tapToCopy = "Tap a hashtag to copy it".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 14
        static let wellCornerRadius: CGFloat = 22
        static let wellPadding: CGFloat = 18
        static let tagSpacing: CGFloat = 12
        static let rowSpacing: CGFloat = 12
    }

    let hashtags: [CloudHashtag]
    let analyzedPostsText: String
    let onCopy: (CloudHashtag) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
            header
            cloudWell
            Text(Strings.tapToCopy)
                .font(.caption)
                .foregroundColor(.secondary)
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
            ForEach(hashtags, id: \.self) { hashtag in
                let seed = TagSeed(hashtag: hashtag.name)
                FloatingTagView(hashtag: hashtag, seed: seed, onTap: { onCopy(hashtag) })
                    .layoutValue(key: TagSeedKey.self, value: seed)
            }
        }
        .padding(Constants.wellPadding)
        .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius))
    }
}

#Preview {
    TopHashtagsView(
        hashtags: [("#travel", 10, TagProminence.high), ("#wanderlust", 6, .medium), ("#nature", 3, .low)]
            .map { CloudHashtag(name: $0.0, postCount: $0.1, prominence: $0.2, accessibilityLabel: $0.0) },
        analyzedPostsText: "10 posts",
        onCopy: { _ in })
    .padding(.vertical)
    .background(Color.bgFillColor)
}
