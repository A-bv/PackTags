import SwiftUI
import NeumorphicSwiftUI

/// The two-column overview grid. Each item arrives display-ready from the view
/// model, so the grid only lays out and styles.
struct OverviewGridView: View {
    let items: [AnalyticsOverviewItem]

    private enum Constants {
        static let columnsCount: Int = 2
        static let columnsSpacing: CGFloat = 20
        static let rowSpacing: CGFloat = 6
        static let cellCornerRadius: CGFloat = 15
        static let horizontalPadding: CGFloat = 20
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
            }
        }
        .padding(.horizontal, Constants.horizontalPadding)
    }

    private func cell(_ item: AnalyticsOverviewItem) -> some View {
        VStack(alignment: .leading, spacing: Constants.rowSpacing) {
            HStack {
                Text(item.label)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer(minLength: 0)
                Image(systemName: item.systemImageName)
                    .font(.body)
                    .foregroundColor(.brandAccent)
            }
            Text(item.value)
                .font(.title)
                .foregroundColor(Color(UIColor.label))
                .fontWeight(.bold)
            Text(item.subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: Constants.cellCornerRadius)
                .fill(Color.statsFillColor).neumorphicShadow())
    }
}
