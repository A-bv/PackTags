import SwiftUI

struct BarChartView: View {
    private enum Constants {
        static let barWidth: CGFloat = 16
        static let barSpacing: CGFloat = 6
        static let areaHeight: CGFloat = BarChartPostModel.maxBarHeight + BarChartPostModel.baselineBarHeight
        static let labelsTopSpacing: CGFloat = 8
        static let averageLineDash: [CGFloat] = [4, 3]
        static let averageLineOpacity: CGFloat = 0.6
        static let unselectedBarOpacity: CGFloat = 0.35
        static let averageLabelSpacing: CGFloat = 4
        static let slideStartDistance: CGFloat = 8
    }

    private enum Strings {
        static let avg = "Avg".localized()
        static let oldest = "Oldest".localized()
        static let newest = "Newest".localized()
    }

    var posts: [BarChartPostModel]
    var selectedPostId: Int
    var colors: [Color]
    var averageBarHeight: CGFloat
    var spokenSelectThePost: String
    var spokenPosition: (Int) -> String
    var spokenValue: (BarChartPostModel) -> String
    var onSelect: (Int) -> Void
    var onSlide: (CGFloat) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var averageLabelWidth: CGFloat = 0
    @State private var barsRowWidth: CGFloat = 0
    @GestureState private var slideDirection: SlideDirection?

    private enum SlideDirection {
        case acrossTheBars
        case alongThePage
    }

    private var postsOldestToLatest: [BarChartPostModel] {
        posts.reversed()
    }

    var body: some View {
        VStack(spacing: Constants.labelsTopSpacing) {
            ZStack(alignment: .bottom) {
                averageLine
                barsRow
                    .padding(.trailing, showsTheAverageLabel ? averageLabelWidth + Constants.averageLabelSpacing : 0)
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .contentShape(Rectangle())
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { barsRowWidth = $0 }
        .onTapGesture(coordinateSpace: .local) { location in slide(to: location) }
        .simultaneousGesture(slideAcrossTheBars)
    }

    var slideAcrossTheBars: some Gesture {
        DragGesture(minimumDistance: Constants.slideStartDistance)
            .updating($slideDirection) { value, direction, _ in
                direction = direction ?? Self.slideDirection(of: value.translation)
            }
            .onChanged { value in
                let direction = slideDirection ?? Self.slideDirection(of: value.translation)
                guard direction == .acrossTheBars else { return }
                slide(to: value.location)
            }
    }

    private static func slideDirection(of translation: CGSize) -> SlideDirection {
        abs(translation.width) >= abs(translation.height) ? .acrossTheBars : .alongThePage
    }

    func slide(to location: CGPoint) {
        guard barsRowWidth > 0 else { return }
        onSlide(location.x / barsRowWidth)
    }

    func bar(for post: BarChartPostModel) -> some View {
        let isSelected = selectedPostId == post.id
        let fill: AnyShapeStyle = isSelected
            ? AnyShapeStyle(LinearGradient(colors.first ?? .brandAccentLight, colors.last ?? .brandAccentDeep))
            : AnyShapeStyle(Color.brandAccent.opacity(Constants.unselectedBarOpacity))
        return RoundedRectangle(cornerRadius: Constants.barWidth / 2)
            .fill(fill)
            .frame(width: Constants.barWidth, height: post.barHeight)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .contentShape(.accessibility, Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenPosition(post.id))
            .accessibilityValue(spokenValue(post))
            .accessibilityHint(spokenSelectThePost)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityAction { onSelect(post.id) }
    }

    var showsTheAverageLabel: Bool {
        !dynamicTypeSize.isAccessibilitySize
    }

    var averageLine: some View {
        HStack(spacing: Constants.averageLabelSpacing) {
            HorizontalLine()
                .stroke(style: StrokeStyle(lineWidth: 1, dash: Constants.averageLineDash))
                .foregroundColor(Color.secondary.opacity(Constants.averageLineOpacity))
                .frame(height: 1)
            if showsTheAverageLabel {
                Text(Strings.avg)
                    .font(.footnote)
                    .foregroundColor(.secondaryText)
                    .fixedSize()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { averageLabelWidth = $0 }
                    .frame(height: 1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, averageBarHeight)
        .accessibilityHidden(true)
    }

    var endLabels: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 0) {
                    Text(Strings.oldest)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(Strings.newest)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack {
                    Text(Strings.oldest)
                    Spacer()
                    Text(Strings.newest)
                }
                .lineLimit(1)
            }
        }
        .font(.footnote)
        .foregroundColor(.secondaryText)
        .accessibilityHidden(true)
    }
}

struct HorizontalLine: Shape {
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
        colors: [.brandAccentLight, .brandAccentDeep],
        averageBarHeight: BarChartPostModel.barHeight(rate: 40, maxRate: 60),
        spokenSelectThePost: "Double-tap to select this post.",
        spokenPosition: { "Post \($0)" },
        spokenValue: { $0.rateText },
        onSelect: { _ in },
        onSlide: { _ in })
    .padding()
}
