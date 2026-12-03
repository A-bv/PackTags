import SwiftUI
import NeumorphicSwiftUI

struct TopHashtagsView: View {
    private enum Strings {
        static let title = "Top hashtags".localized()
        static let pickToCopy = "Tap hashtags to pick the ones to copy".localized()
        static let copied = "Copied".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 8
        static let wellCornerRadius: CGFloat = 22
        static let wellPadding: CGFloat = 12
        static let tagSpacing: CGFloat = 12
        static let rowSpacing: CGFloat = 6
        static let copyButtonHorizontalPadding: CGFloat = 8
        static let copyButtonVerticalPadding: CGFloat = 4
        static let copiedConfirmationDuration: Duration = .seconds(1.5)
    }

    let hashtags: [CloudHashtag]
    let analyzedPostsText: String
    let copyButtonTitle: String
    let canCopy: Bool
    let onToggle: (CloudHashtag) -> Void
    let onCopy: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsCopiedConfirmation = false
    @State private var motion = TagCloudMotion()
    @State private var tagSizes: [String: CGSize] = [:]
    @State private var cloudSize: CGSize = .zero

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

    var cloudLayout: TagCloudLayout {
        TagCloudLayout(spacing: Constants.tagSpacing, rowSpacing: Constants.rowSpacing)
    }

    var cloudWell: some View {
        cloudLayout {
            ForEach(hashtags, id: \.name) { hashtag in
                FloatingTagView(hashtag: hashtag, onTap: { selectAndKick(hashtag) })
                    .onGeometryChange(for: CGSize.self) { proxy in
                        proxy.size
                    } action: { size in
                        tagSizes[hashtag.name] = size
                    }
                    .offset(motion.offsets[hashtag.name] ?? .zero)
                    .layoutValue(key: TagSeedKey.self, value: TagSeed(hashtag: hashtag.name))
            }
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            cloudSize = size
        }
        .onChange(of: tagSizes) { prepareMotionAtRest() }
        .onChange(of: cloudSize) { prepareMotionAtRest() }
        .task(id: motion.kickCount) { await motion.settle() }
        .padding(Constants.wellPadding)
        .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius))
    }

    func selectAndKick(_ hashtag: CloudHashtag) {
        onToggle(hashtag)
        guard !reduceMotion else { return }
        motion.kick(hashtag.name)
    }

    func prepareMotionAtRest() {
        let names = hashtags.map(\.name)
        let sizes = names.compactMap { tagSizes[$0] }
        guard sizes.count == names.count else { return }
        let frames = cloudLayout.restingFrames(sizes: sizes, seeds: names.map(TagSeed.init(hashtag:)), width: cloudSize.width)
        motion.prepare(restingFrames: Dictionary(uniqueKeysWithValues: zip(names, frames)), bounds: cloudSize)
    }

    var copyButton: some View {
        Button(action: copyAndConfirm) {
            Label(
                showsCopiedConfirmation ? Strings.copied : copyButtonTitle,
                systemImage: showsCopiedConfirmation ? "checkmark" : "doc.on.doc")
                .font(.headline)
                .foregroundColor(.brandAccent)
                .padding(.horizontal, Constants.copyButtonHorizontalPadding)
                .padding(.vertical, Constants.copyButtonVerticalPadding)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .frame(maxWidth: .infinity)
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
