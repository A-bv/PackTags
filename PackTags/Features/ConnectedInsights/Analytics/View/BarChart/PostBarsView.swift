import SwiftUI
import NeumorphicSwiftUI

struct PostBarsView: View {
    let posts: [BarChartPostModel]
    let selectedPostId: Int
    let averageBarHeight: CGFloat
    let colors: [Color]
    let caption: String
    let spokenTapABar: String
    let spokenSelectThePost: String
    let spokenPosition: (Int) -> String
    let spokenValue: (BarChartPostModel) -> String
    let onSelect: (Int) -> Void

    private enum Constants {
        static let wellCornerRadius: CGFloat = 18
        static let wellPadding: CGFloat = 8
        static let innerSpacing: CGFloat = 6
    }

    var body: some View {
        VStack(spacing: Constants.innerSpacing) {
            BarChartView(
                posts: posts,
                selectedPostId: selectedPostId,
                colors: colors,
                averageBarHeight: averageBarHeight,
                spokenTapABar: spokenTapABar,
                spokenSelectThePost: spokenSelectThePost,
                spokenPosition: spokenPosition,
                spokenValue: spokenValue,
                onSelect: onSelect)
                .padding(Constants.wellPadding)
                .neumorphicInnerShadow(
                    in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius))
            Text(caption)
                .font(.footnote)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityHidden(true)
        }
    }
}
