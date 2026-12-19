import SwiftUI

struct OverviewGridView: View {
    let items: [AnalyticsOverviewItem]

    private enum Constants {
        static let columnsCount: Int = 2
        static let columnsCountWithVeryLargeText: Int = 1
        static let columnsSpacing: CGFloat = 12
        static let rowSpacing: CGFloat = 2
        static let valueToSubtitleSpacing: CGFloat = 6
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var valueLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Constants.rowSpacing))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Constants.valueToSubtitleSpacing))
    }

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Constants.columnsSpacing),
            count: dynamicTypeSize.isAccessibilitySize ? Constants.columnsCountWithVeryLargeText : Constants.columnsCount)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: Constants.columnsSpacing) {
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
                    .foregroundColor(.secondaryText)
                Spacer(minLength: 0)
                if !dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: item.systemImageName)
                        .font(.footnote)
                        .foregroundColor(.secondaryText)
                }
            }
            valueLayout {
                Text(item.value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundColor(Color(UIColor.label))
                Text(item.subtitle)
                    .font(.footnote)
                    .foregroundColor(.secondaryText)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.8)
            }
        }
        .analyticsWell()
    }
}
