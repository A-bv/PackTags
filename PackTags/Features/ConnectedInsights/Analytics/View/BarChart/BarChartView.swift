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
    var onSelect: (Int) -> Void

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
            }
            .frame(height: Constants.areaHeight)
            endLabels
        }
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
            .accessibilityLabel(Text(post.post))
            .accessibilityValue(Text(post.rateText))
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { select(post) }
    }

    var averageLine: some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(Strings.avg)
                .font(.caption)
                .foregroundColor(.secondary)
            HorizontalLine()
                .stroke(style: StrokeStyle(lineWidth: 1, dash: Constants.averageLineDash))
                .foregroundColor(Color.brandAccent.opacity(Constants.averageLineOpacity))
                .frame(height: 1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, averageBarHeight)
    }

    var endLabels: some View {
        HStack {
            Text(Strings.older)
                .foregroundColor(.secondary)
            Spacer()
            Text(Strings.tapABar)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .accessibilityHidden(true)
            Spacer()
            Text(Strings.latestPost)
                .fontWeight(latestPostIsSelected ? .semibold : .regular)
                .foregroundColor(latestPostIsSelected ? .brandAccent : .secondary)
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
        onSelect: { _ in })
    .padding()
}
