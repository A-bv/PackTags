import SwiftUI
import NeumorphicSwiftUI

struct TopHashtagsView: View {
    private enum Strings {
        static let title = "Top hashtags".localized()
        static let copied = "Copied".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 12
        static let wellCornerRadius: CGFloat = 22
        static let wellPadding: CGFloat = 18
        static let wellDepth: CGFloat = 9
        static let wellShadowRadius: CGFloat = 9
        static let tagSpacing: CGFloat = 12
        static let rowSpacing: CGFloat = 8
        static let copyButtonHorizontalPadding: CGFloat = 20
        static let copyButtonVerticalPadding: CGFloat = 8
        static let copiedConfirmationDuration: Duration = .seconds(1.5)
        static let shortestDragDistance: CGFloat = 8
    }

    let hashtags: [CloudHashtag]
    let analyzedPostsText: String
    let copyButtonTitle: String
    let copyButtonTitlesInEveryState: [String]
    let canCopy: Bool
    let onToggle: (CloudHashtag) -> Void
    let onCopy: () -> Void

    @State private var showsCopiedConfirmation = false
    @State private var drag = TagCloudDrag()
    @State private var tagSizes: [String: CGSize] = [:]
    @State private var cloudSize: CGSize = .zero

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
            header
            cloudWell
            copyButton
        }
        .padding(.horizontal, SmartGLayout.screenMargin)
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
                FloatingTagView(hashtag: hashtag, onTap: { onToggle(hashtag) })
                    .onGeometryChange(for: CGSize.self) { proxy in
                        proxy.size
                    } action: { size in
                        tagSizes[hashtag.name] = size
                    }
                    .offset(drag.offset(of: hashtag.name))
                    .zIndex(drag.stackingPosition(of: hashtag.name))
                    .highPriorityGesture(dragGesture(for: hashtag))
                    .layoutValue(key: TagSeedKey.self, value: TagSeed(hashtag: hashtag.name))
            }
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            cloudSize = size
        }
        .onChange(of: hashtags.map(\.name)) { drag = TagCloudDrag() }
        .padding(Constants.wellPadding)
        .neumorphicInnerShadow(
            in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius),
            depth: Constants.wellDepth,
            radius: Constants.wellShadowRadius)
    }

    func dragGesture(for hashtag: CloudHashtag) -> some Gesture {
        DragGesture(minimumDistance: Constants.shortestDragDistance)
            .onChanged { value in
                guard let restingFrame = restingFrames[hashtag.name] else { return }
                drag.drag(hashtag.name, by: value.translation, restingFrame: restingFrame, bounds: cloudSize)
            }
            .onEnded { _ in drag.endDrag() }
    }

    var restingFrames: [String: CGRect] {
        let names = hashtags.map(\.name)
        let sizes = names.compactMap { tagSizes[$0] }
        guard sizes.count == names.count else { return [:] }
        let frames = cloudLayout.restingFrames(
            sizes: sizes, seeds: names.map(TagSeed.init(hashtag:)), width: cloudSize.width)
        return Dictionary(uniqueKeysWithValues: zip(names, frames))
    }

    var copyButton: some View {
        Button(action: copyAndConfirm) {
            ZStack {
                ForEach(Array(copyButtonTitlesInEveryState.enumerated()), id: \.offset) { _, title in
                    copyLabel(title, systemImage: "doc.on.doc").hidden()
                }
                copyLabel(Strings.copied, systemImage: "checkmark").hidden()
                copyLabel(
                    showsCopiedConfirmation ? Strings.copied : copyButtonTitle,
                    systemImage: showsCopiedConfirmation ? "checkmark" : "doc.on.doc")
            }
            .padding(.horizontal, Constants.copyButtonHorizontalPadding)
            .padding(.vertical, Constants.copyButtonVerticalPadding)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .frame(maxWidth: .infinity)
        .disabled(!canCopy)
    }

    func copyLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
            .foregroundColor(.brandAccent)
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
        hashtags: ["#travel", "#wanderlust", "#nature"]
            .map { CloudHashtag(name: $0, isSelected: false, accessibilityLabel: $0) },
        analyzedPostsText: "10 posts",
        copyButtonTitle: "Copy 3 hashtags",
        copyButtonTitlesInEveryState: ["Copy 3 hashtags", "Copy 1 selected", "Copy 3 selected"],
        canCopy: true,
        onToggle: { _ in },
        onCopy: {})
    .padding(.vertical)
    .background(Color.bgFillColor)
}
