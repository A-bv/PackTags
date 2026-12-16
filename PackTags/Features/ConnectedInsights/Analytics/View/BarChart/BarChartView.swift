import SwiftUI

struct BarChartView: View {
    private enum Constants {
        static let barWidth: CGFloat = 16
        static let barSpacing: CGFloat = 6
        static let areaHeight: CGFloat = BarChartPostModel.maxBarHeight + BarChartPostModel.baselineBarHeight
        static let labelsTopSpacing: CGFloat = 8
        static let averageLineDash: [CGFloat] = [4, 3]
        static let averageLineOpacity: CGFloat = 0.45
        static let unselectedBarOpacity: CGFloat = 0.35
        static let averageLabelSpacing: CGFloat = 4
    }

    private enum Strings {
        static let avg = "avg".localized()
        static let older = "older".localized()
        static let tapABar = "tap a bar".localized()
        static let latestPost = "latest post".localized()
    }

    var posts: [BarChartPostModel]
    var selectedPostId: Int
    var colors: [Color]
    var averageBarHeight: CGFloat
    var spokenTapABar: String
    var spokenSelectThePost: String
    var spokenPosition: (Int) -> String
    var spokenValue: (BarChartPostModel) -> String
    var onSelect: (Int) -> Void

    @State private var averageLabelWidth: CGFloat = 0

    private var postsOldestToLatest: [BarChartPostModel] {
        posts.reversed()
    }

    private var latestPostIsSelected: Bool {
        selectedPostId == posts.first?.id
    }

    var body: some View {
        VStack(spacing: Constants.labelsTopSpacing) {
            ZStack(alignment: .bottom) {
                averageLine
                barsRow
                    .padding(.trailing, averageLabelWidth + Constants.averageLabelSpacing)
            }
            .frame(height: Constants.areaHeight)
            endLabels
        }
        .accessibilityElement(children: .contain)
    }
}

private extension BarChartView {
    var barsRow: some View {
        HStack(alignment: .bottom, spacing: Constants.barSpacing) {
            ForEach(postsOldestToLatest) { post in
                bar(for: post)
            }
        }
        .frame(maxWidth: .infinity)
    }

    func bar(for post: BarChartPostModel) -> some View {
        let isSelected = selectedPostId == post.id
        let fill: AnyShapeStyle = isSelected
            ? AnyShapeStyle(LinearGradient(colors.first ?? .brandAccentDeep, colors.last ?? .brandAccentLight))
            : AnyShapeStyle(Color.brandAccent.opacity(Constants.unselectedBarOpacity))
        return RoundedRectangle(cornerRadius: Constants.barWidth / 2)
            .fill(fill)
            .frame(width: Constants.barWidth, height: post.barHeight)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { select(post) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenPosition(post.id))
            .accessibilityValue(spokenValue(post))
            .accessibilityHint(spokenSelectThePost)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityAction { select(post) }
    }

    var averageLine: some View {
        HStack(spacing: Constants.averageLabelSpacing) {
            HorizontalLine()
                .stroke(style: StrokeStyle(lineWidth: 1, dash: Constants.averageLineDash))
                .foregroundColor(Color.brandAccent.opacity(Constants.averageLineOpacity))
                .frame(height: 1)
            Text(Strings.avg)
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { averageLabelWidth = $0 }
                .frame(height: 1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, averageBarHeight)
        .accessibilityHidden(true)
    }

    var endLabels: some View {
        HStack {
            Text(Strings.older)
                .foregroundColor(.secondary)
                .accessibilityHidden(true)
            Spacer()
            Text(Strings.tapABar)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .accessibilityLabel(spokenTapABar)
                .accessibilitySortPriority(1)
            Spacer()
            Text(Strings.latestPost)
                .fontWeight(latestPostIsSelected ? .semibold : .regular)
                .foregroundColor(latestPostIsSelected ? .brandAccent : .secondary)
                .accessibilityHidden(true)
        }
        .font(.caption)
    }

    func select(_ post: BarChartPostModel) {
        withAnimation(.easeOut) {
            onSelect(post.id)
        }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
}

private struct HorizontalLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

#Preview {
    let data = (0..<6).map { index in
        BarChartPostModel(
            id: index,
            post: "\(index + 1)",
            rate: CGFloat(60 - index * 7),
            rateText: "\(60 - index * 7)",
            barHeight: BarChartPostModel.barHeight(rate: CGFloat(60 - index * 7), maxRate: 60))
    }
    return BarChartView(
        posts: data,
        selectedPostId: 0,
        colors: [.brandAccentDeep, .brandAccentLight],
        averageBarHeight: BarChartPostModel.barHeight(rate: 40, maxRate: 60),
        spokenTapABar: "Tap a bar to see a post.",
        spokenSelectThePost: "Double-tap to select this post.",
        spokenPosition: { "Post \($0)" },
        spokenValue: { $0.rateText },
        onSelect: { _ in })
    .padding()
}
