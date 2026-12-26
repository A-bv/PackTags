import SwiftUI
import NeumorphicSwiftUI

private enum Constants {
    static let sectionSpacing: CGFloat = 12
    static let wellCornerRadius: CGFloat = 22
    static let wellPadding: CGFloat = 22
    static let wellDepth: CGFloat = 9
    static let wellShadowRadius: CGFloat = 9
    static let tagSpacing: CGFloat = 12
    static let rowSpacing: CGFloat = 8
    static let compactRowSpacing: CGFloat = 4
    static let shortestDragDistance: CGFloat = 8
    static let wellSpace = "cloudWell"
}

struct TopHashtagsView<Placeholder: View>: View {
    let hashtags: [CloudHashtag]
    let title: String
    let spokenSummary: String?
    let onToggle: (CloudHashtag) -> Void
    @ViewBuilder let placeholder: () -> Placeholder

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @State private var drag = TagCloudDrag()
    @State private var tagSizes: [String: CGSize] = [:]
    @State private var cloudFrame: CGRect = .zero
    @State private var wellSize: CGSize = .zero
    @State private var showsCompactCloud = false

    var body: some View {
        if isVoiceOverOn, let spokenSummary {
            pool
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spokenSummary)
                .accessibilityAddTraits(.isHeader)
        } else {
            pool
                .accessibilityElement(children: .contain)
        }
    }
}

private extension TopHashtagsView {
    var pool: some View {
        VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
            header
            cloudWell
        }
        .padding(.horizontal, SmartGLayout.screenMargin)
    }

    var header: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(Color(UIColor.label))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    func cloudLayout(isCompact: Bool) -> TagCloudLayout {
        TagCloudLayout(
            spacing: Constants.tagSpacing,
            rowSpacing: isCompact ? Constants.compactRowSpacing : Constants.rowSpacing)
    }

    var cloudWell: some View {
        Group {
            if hashtags.isEmpty {
                ViewThatFits(in: .vertical) {
                    placeholder()
                    ScrollView { placeholder() }
                }
            } else {
                ViewThatFits(in: .vertical) {
                    cloud(isCompact: false)
                    cloud(isCompact: true)
                    ScrollView { cloud(isCompact: true) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .coordinateSpace(.named(Constants.wellSpace))
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            wellSize = size
        }
        .padding(Constants.wellPadding)
        .neumorphicInnerShadow(
            in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius),
            depth: Constants.wellDepth,
            radius: Constants.wellShadowRadius)
    }

    func cloud(isCompact: Bool) -> some View {
        let layout = cloudLayout(isCompact: isCompact)
        return layout {
            ForEach(hashtags, id: \.name) { hashtag in
                FloatingTagView(hashtag: hashtag, isCompact: isCompact, onTap: { onToggle(hashtag) })
                    .onGeometryChange(for: CGSize.self) { proxy in
                        proxy.size
                    } action: { size in
                        tagSizes[hashtag.name] = size
                    }
                    .offset(drag.offset(of: hashtag.name))
                    .zIndex(drag.stackingPosition(of: hashtag.name))
                    .highPriorityGesture(dragGesture(for: hashtag), including: canDragTags ? .all : .subviews)
                    .layoutValue(key: TagSeedKey.self, value: TagSeed(hashtag: hashtag.name))
            }
        }
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named(Constants.wellSpace))
        } action: { frame in
            cloudFrame = frame
            showsCompactCloud = isCompact
        }
        .onChange(of: hashtags.map(\.name)) { drag = TagCloudDrag() }
    }

    var canDragTags: Bool {
        !dynamicTypeSize.isAccessibilitySize
    }

    func dragGesture(for hashtag: CloudHashtag) -> some Gesture {
        DragGesture(minimumDistance: Constants.shortestDragDistance)
            .onChanged { value in
                guard let restingFrame = restingFrames[hashtag.name] else { return }
                drag.drag(hashtag.name, by: value.translation, restingFrame: restingFrame, area: dragArea)
            }
            .onEnded { _ in drag.endDrag() }
    }

    var restingFrames: [String: CGRect] {
        let names = hashtags.map(\.name)
        let sizes = names.compactMap { tagSizes[$0] }
        guard sizes.count == names.count else { return [:] }
        let frames = cloudLayout(isCompact: showsCompactCloud).restingFrames(
            sizes: sizes, seeds: names.map(TagSeed.init(hashtag:)), width: cloudFrame.width)
        return Dictionary(uniqueKeysWithValues: zip(names, frames))
    }

    var dragArea: CGRect {
        let cloudBounds = CGRect(origin: .zero, size: cloudFrame.size)
        let wellInCloudSpace = CGRect(
            origin: CGPoint(x: -cloudFrame.minX, y: -cloudFrame.minY),
            size: wellSize)
        return cloudBounds.union(wellInCloudSpace)
    }
}

#Preview {
    TopHashtagsView(
        hashtags: ["#travel", "#wanderlust", "#nature"]
            .map { CloudHashtag(name: $0, isSelected: false, prominence: 0.5, accessibilityLabel: $0) },
        title: "Hashtags of the 10 top posts for #travel",
        spokenSummary: "Hashtags of the 10 top posts for hashtag travel",
        onToggle: { _ in },
        placeholder: { SmartGExplainerView() })
    .padding(.vertical)
    .background(Color.bgFillColor)
}
