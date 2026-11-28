import SwiftUI
import NeumorphicSwiftUI

/// The recessed bar-chart well plus its selected-post caption.
struct PostBarsView: View {
    let posts: [BarChartPostModel]
    let selectedPostId: Int
    let averageRate: Double
    let maxRate: Double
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
                averageRate: averageRate,
                maxRate: maxRate,
                onSelect: onSelect)
                .padding(Constants.wellPadding)
                .neumorphicInnerShadow(
                    in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius))
            Text(caption)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}
