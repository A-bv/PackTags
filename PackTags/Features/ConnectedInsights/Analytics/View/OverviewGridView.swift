import SwiftUI
import NeumorphicSwiftUI

struct OverviewGridView: View {
    let items: [AnalyticsOverviewItem]

    private enum Constants {
        static let columnsCount: Int = 2
        static let columnsSpacing: CGFloat = 16
        static let rowSpacing: CGFloat = 2
        static let valueToSubtitleSpacing: CGFloat = 6
        static let cellHorizontalPadding: CGFloat = 14
        static let cellVerticalPadding: CGFloat = 10
        static let cellCornerRadius: CGFloat = 15
    }

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Constants.columnsSpacing),
            count: Constants.columnsCount)
    }

    var body: some View {
        LazyVGrid(columns: columns) {
            ForEach(items) { item in
                cell(item)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(item.spokenLabel)
            }
        }
    }

    private func cell(_ item: AnalyticsOverviewItem) -> some View {
        VStack(alignment: .leading, spacing: Constants.rowSpacing) {
            HStack {
                Text(item.label)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
                Image(systemName: item.systemImageName)
                    .font(.footnote)
                    .foregroundColor(.brandAccent)
            }
            HStack(alignment: .firstTextBaseline, spacing: Constants.valueToSubtitleSpacing) {
                Text(item.value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(Color(UIColor.label))
                Text(item.subtitle)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Constants.cellHorizontalPadding)
        .padding(.vertical, Constants.cellVerticalPadding)
        .background(
            RoundedRectangle(cornerRadius: Constants.cellCornerRadius)
                .fill(Color.statsFillColor).neumorphicShadow())
    }
}
