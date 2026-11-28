import SwiftUI
import NeumorphicSwiftUI

/// The most used hashtags of the searched posts, floating in a recessed well. A tag's
/// size follows how many posts use it, and tapping it copies the hashtag.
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

    let hashtags: [RankedHashtag]
    let postsSummary: String
    let postCountText: (Int) -> String
    let onCopy: (RankedHashtag) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
            header
            cloud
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
            Text(postsSummary)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    var cloud: some View {
        TagCloudLayout(spacing: Constants.tagSpacing, rowSpacing: Constants.rowSpacing) {
            ForEach(hashtags, id: \.self) { hashtag in
                let seed = TagSeed(hashtag: hashtag.name)
                FloatingTagView(
                    hashtag: hashtag,
                    prominence: TagProminence(postCount: hashtag.postCount, topPostCount: topPostCount),
                    seed: seed,
                    postCountText: postCountText(hashtag.postCount),
                    onTap: { onCopy(hashtag) })
                .layoutValue(key: TagSeedKey.self, value: seed)
            }
        }
        .padding(Constants.wellPadding)
        .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius))
    }

    /// The hashtags arrive most used first.
    var topPostCount: Int {
        hashtags.first?.postCount ?? 0
    }
}

#Preview {
    TopHashtagsView(
        hashtags: [("#travel", 10), ("#wanderlust", 6), ("#explore", 5), ("#adventure", 3), ("#nature", 3)]
            .map { RankedHashtag(name: $0.0, postCount: $0.1) },
        postsSummary: "10 posts",
        postCountText: { "\($0) posts" },
        onCopy: { _ in })
    .padding(.vertical)
    .background(Color.bgFillColor)
}
