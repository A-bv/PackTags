import SwiftUI
import NeumorphicSwiftUI

struct PostBarsView: View {
    let posts: [BarChartPostModel]
    let selectedPostId: Int
    let averageBarHeight: CGFloat
    let colors: [Color]
    let caption: String
    let onSelect: (Int) -> Void

    private enum Constants {
        static let wellCornerRadius: CGFloat = 18
        static let wellPadding: CGFloat = 14
        static let innerSpacing: CGFloat = 10
    }

    var body: some View {
        VStack(spacing: Constants.innerSpacing) {
            BarChartView(
                posts: posts,
                selectedPostId: selectedPostId,
                colors: colors,
                averageBarHeight: averageBarHeight,
                onSelect: onSelect)
                .padding(Constants.wellPadding)
                .neumorphicInnerShadow(
                    in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius))
            Text(caption)
                .font(.footnote)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}
