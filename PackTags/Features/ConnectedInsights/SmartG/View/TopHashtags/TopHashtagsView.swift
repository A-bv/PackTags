import SwiftUI
import NeumorphicSwiftUI

struct TopHashtagsView: View {
    private enum Strings {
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
    let title: String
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
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(Color(UIColor.label))
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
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
            copyLabelKeepingOneSize
        }
        .buttonStyle(CopyButtonStyle())
        .disabled(!canCopy && !showsCopiedConfirmation)
        .frame(maxWidth: .infinity)
    }

    var copyLabelKeepingOneSize: some View {
        ZStack {
            ForEach(Array(copyButtonTitlesInEveryState.enumerated()), id: \.offset) { _, title in
                copyLabel(title, systemImage: "doc.on.doc", color: .brandAccent).hidden()
            }
            copyLabel(Strings.copied, systemImage: "checkmark", color: .brandAccent).hidden()
            visibleCopyLabel
        }
        .padding(.horizontal, Constants.copyButtonHorizontalPadding)
        .padding(.vertical, Constants.copyButtonVerticalPadding)
    }

    var visibleCopyLabel: some View {
        copyLabel(visibleCopyTitle, systemImage: visibleCopySymbol, color: canCopy ? .brandAccent : .secondary)
    }

    var visibleCopyTitle: String {
        showsCopiedConfirmation ? Strings.copied : copyButtonTitle
    }

    var visibleCopySymbol: String {
        if showsCopiedConfirmation { return "checkmark" }
        return canCopy ? "doc.on.doc" : "hand.tap"
    }

    func copyLabel(_ title: String, systemImage: String, color: Color) -> some View {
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
    TopHashtagsView(
        hashtags: ["#travel", "#wanderlust", "#nature"]
            .map { CloudHashtag(name: $0, isSelected: false, prominence: 0.5, accessibilityLabel: $0) },
        title: "Hashtags of the 10 top posts for #travel",
        copyButtonTitle: "Copy 3 hashtags",
        copyButtonTitlesInEveryState: ["Choose hashtags", "Copy 1 hashtag", "Copy 3 hashtags"],
        canCopy: true,
        onToggle: { _ in },
        onCopy: {})
    .padding(.vertical)
    .background(Color.bgFillColor)
}
