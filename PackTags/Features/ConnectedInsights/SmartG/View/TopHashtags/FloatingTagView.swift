import SwiftUI

struct FloatingTagView: View {
    private enum Constants {
        static let horizontalPadding: CGFloat = 12
        static let verticalPadding: CGFloat = 11
        static let compactVerticalPadding: CGFloat = 6
        static let compactFontScale: CGFloat = 0.85
        static let smallestTextScale: CGFloat = 0.4
        static let cornerRadius: CGFloat = 12
        static let unselectedFillOpacityInLight: CGFloat = 0.12
        static let unselectedFillOpacityInDark: CGFloat = 0.18
        static let lightEdgeOpacity: CGFloat = 0.45
        static let lightEdgeWidth: CGFloat = 1
        static let selectedBadgeOverhang: CGFloat = 7
        static let shadowOpacity: CGFloat = 0.28
        static let shadowRadius: CGFloat = 5
        static let shadowDrop: CGFloat = 4
    }

    @ScaledMetric(relativeTo: .headline) private var leastUsedFontSize: CGFloat = 13
    @ScaledMetric(relativeTo: .headline) private var mostUsedFontSize: CGFloat = 24

    @Environment(\.colorScheme) private var colorScheme

    let hashtag: CloudHashtag
    var isCompact = false
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(hashtag.name)
                .font(fontSizedByUse)
                .lineLimit(1)
                .minimumScaleFactor(Constants.smallestTextScale)
                .foregroundColor(textColor)
                .padding(.horizontal, Constants.horizontalPadding)
                .padding(.vertical, isCompact ? Constants.compactVerticalPadding : Constants.verticalPadding)
                .background(shape.fill(fill))
                .overlay(shape.strokeBorder(lightEdgeColor, lineWidth: Constants.lightEdgeWidth))
                .overlay(alignment: .topTrailing) { selectedBadge }
                .shadow(
                    color: shadowColor,
                    radius: Constants.shadowRadius,
                    y: Constants.shadowDrop)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(hashtag.accessibilityLabel))
        .accessibilityAddTraits(hashtag.isSelected ? .isSelected : [])
    }
}

private extension FloatingTagView {
    var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Constants.cornerRadius)
    }

    var fontSizedByUse: Font {
        let fullSize = leastUsedFontSize + (mostUsedFontSize - leastUsedFontSize) * hashtag.prominence
        return .system(size: isCompact ? fullSize * Constants.compactFontScale : fullSize, weight: .semibold)
    }

    var textColor: Color {
        hashtag.isSelected ? .white : .brandAccentForeground
    }

    var fill: AnyShapeStyle {
        hashtag.isSelected
            ? AnyShapeStyle(LinearGradient.aurora)
            : AnyShapeStyle(Color.brandAccent.opacity(unselectedFillOpacity))
    }

    var unselectedFillOpacity: CGFloat {
        colorScheme == .dark ? Constants.unselectedFillOpacityInDark : Constants.unselectedFillOpacityInLight
    }

    var lightEdgeColor: Color {
        hashtag.isSelected ? .white.opacity(Constants.lightEdgeOpacity) : .clear
    }

    var shadowColor: Color {
        hashtag.isSelected ? .brandAccent.opacity(Constants.shadowOpacity) : .clear
    }

    @ViewBuilder var selectedBadge: some View {
        if hashtag.isSelected {
            Image(systemName: "checkmark.circle.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(Color.brandAccent, Color.white)
                .font(.subheadline.weight(.bold))
                .dynamicTypeSize(...DynamicTypeSize.largestForASymbolInACircle)
                .offset(x: Constants.selectedBadgeOverhang, y: -Constants.selectedBadgeOverhang)
        }
    }
}
