import SwiftUI

struct FloatingTagView: View {
    private enum Strings {
        static let selectHint = "Selects the hashtag to copy".localized()
    }

    private enum Constants {
        static let horizontalPadding: CGFloat = 10
        static let verticalPadding: CGFloat = 11
        static let leastUsedFontSize: CGFloat = 13
        static let mostUsedFontSize: CGFloat = 24
        static let cornerRadius: CGFloat = 10
        static let seeThroughFillOpacity: CGFloat = 0.55
        static let lightEdgeOpacity: CGFloat = 0.45
        static let lightEdgeWidth: CGFloat = 1
        static let selectedBadgeOverhang: CGFloat = 7
        static let shadowOpacity: CGFloat = 0.28
        static let shadowRadius: CGFloat = 5
        static let shadowDrop: CGFloat = 4
    }

    let hashtag: CloudHashtag
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(hashtag.name)
                .font(fontSizedByUse)
                .foregroundColor(.white)
                .padding(.horizontal, Constants.horizontalPadding)
                .padding(.vertical, Constants.verticalPadding)
                .background(shape.fill(fillColor))
                .overlay(shape.strokeBorder(lightEdgeColor, lineWidth: Constants.lightEdgeWidth))
                .overlay(alignment: .topTrailing) { selectedBadge }
                .shadow(
                    color: Color.brandAccent.opacity(Constants.shadowOpacity),
                    radius: Constants.shadowRadius,
                    y: Constants.shadowDrop)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(hashtag.accessibilityLabel))
        .accessibilityHint(Text(Strings.selectHint))
        .accessibilityAddTraits(hashtag.isSelected ? .isSelected : [])
    }
}

private extension FloatingTagView {
    var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Constants.cornerRadius)
    }

    var fontSizedByUse: Font {
        let size = Constants.leastUsedFontSize
            + (Constants.mostUsedFontSize - Constants.leastUsedFontSize) * hashtag.prominence
        return .system(size: UIFontMetrics(forTextStyle: .headline).scaledValue(for: size), weight: .semibold)
    }

    var fillColor: Color {
        hashtag.isSelected ? .brandAccent : Color.brandAccent.opacity(Constants.seeThroughFillOpacity)
    }

    var lightEdgeColor: Color {
        Color.white.opacity(Constants.lightEdgeOpacity)
    }

    @ViewBuilder var selectedBadge: some View {
        if hashtag.isSelected {
            Image(systemName: "checkmark.circle.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(Color.brandAccent, Color.white)
                .font(.subheadline.weight(.bold))
                .offset(x: Constants.selectedBadgeOverhang, y: -Constants.selectedBadgeOverhang)
        }
    }
}
