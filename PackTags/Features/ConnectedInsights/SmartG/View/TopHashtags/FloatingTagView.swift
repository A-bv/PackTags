import SwiftUI

enum TagSize: CaseIterable {
    case full
    case large
    case medium
    case small

    var textScale: CGFloat {
        switch self {
        case .full: return 1
        case .large: return 0.9
        case .medium: return 0.8
        case .small: return 0.66
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .full, .large: return 14
        case .medium: return 12
        case .small: return 11
        }
    }

    var verticalPadding: CGFloat {
        switch self {
        case .full: return 11
        case .large: return 9
        case .medium: return 7
        case .small: return 6
        }
    }

    var cornerRadius: CGFloat {
        switch self {
        case .full: return 15
        case .large: return 13
        case .medium: return 11
        case .small: return 9
        }
    }
}

struct FloatingTagView: View {
    private enum Constants {
        static let smallestTextScale: CGFloat = 0.4
        static let unselectedFillOpacity: CGFloat = 0.14
        static let lightEdgeOpacity: CGFloat = 0.35
        static let lightEdgeWidth: CGFloat = 1
        static let selectedBadgeOverhang: CGFloat = 7
        static let shadowOpacity: CGFloat = 0.28
        static let shadowRadius: CGFloat = 5
        static let shadowDrop: CGFloat = 4
    }

    @ScaledMetric(relativeTo: .headline) private var leastUsedFontSize: CGFloat = 17
    @ScaledMetric(relativeTo: .headline) private var mostUsedFontSize: CGFloat = 27

    let hashtag: CloudHashtag
    var size = TagSize.full
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(hashtag.name)
                .font(fontSizedByUse)
                .lineLimit(1)
                .minimumScaleFactor(Constants.smallestTextScale)
                .foregroundColor(textColor)
                .padding(.horizontal, size.horizontalPadding)
                .padding(.vertical, size.verticalPadding)
                .background(shape.fill(fill))
                .overlay(shape.strokeBorder(lightEdge, lineWidth: Constants.lightEdgeWidth))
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
        RoundedRectangle(cornerRadius: size.cornerRadius)
    }

    var fontSizedByUse: Font {
        let fullSize = leastUsedFontSize + (mostUsedFontSize - leastUsedFontSize) * hashtag.prominence
        return .system(size: fullSize * size.textScale, weight: .bold)
    }

    var textColor: Color {
        hashtag.isSelected ? .white : .brandAccentForeground
    }

    var fill: AnyShapeStyle {
        hashtag.isSelected
            ? AnyShapeStyle(LinearGradient.seeThroughAurora)
            : AnyShapeStyle(Color.brandAccentForeground.opacity(Constants.unselectedFillOpacity))
    }

    var lightEdge: LinearGradient {
        LinearGradient(.white.opacity(hashtag.isSelected ? Constants.lightEdgeOpacity : 0), .clear)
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
