import SwiftUI
import NeumorphicSwiftUI

private enum ThemeCardConstants {
    static let cornerRadius: CGFloat = 16
    static let imageInset: CGFloat = 5
    static let imageCornerRadius: CGFloat = 12
    static let textSpacing: CGFloat = 2
    static let imageToTextSpacing: CGFloat = 8
    static let dash: [CGFloat] = [6, 5]
    static let dashLineWidth: CGFloat = 1.5
}

struct ThemeCardView: View {
    let name: String
    let detail: String
    let thumbnail: UIImage?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    static func captionHeight(compatibleWith traits: UITraitCollection) -> CGFloat {
        let nameLine = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traits).lineHeight
        let detailLine = UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: traits).lineHeight
        let detail = detailLine * CGFloat(detailLineLimit(hasVeryLargeText: traits.preferredContentSizeCategory.isAccessibilityCategory))
        return ThemeCardConstants.imageToTextSpacing + nameLine + ThemeCardConstants.textSpacing + detail
    }

    private static func detailLineLimit(hasVeryLargeText: Bool) -> Int {
        hasVeryLargeText ? 2 : 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeCardConstants.imageToTextSpacing) {
            picture
            VStack(alignment: .leading, spacing: ThemeCardConstants.textSpacing) {
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color(UIColor.label))
                    .lineLimit(1)
                    .accessibilityLabel(VoiceOver.readingHashtags(in: name))
                Text(detail)
                    .font(.footnote)
                    .foregroundColor(.secondaryText)
                    .lineLimit(Self.detailLineLimit(hasVeryLargeText: dynamicTypeSize.isAccessibilitySize))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var picture: some View {
        RoundedRectangle(cornerRadius: ThemeCardConstants.cornerRadius)
            .fill(Color.statsFillColor)
            .neumorphicShadow()
            .frame(maxHeight: .infinity)
            .overlay {
                thumbnailImage
                    .clipShape(RoundedRectangle(cornerRadius: ThemeCardConstants.imageCornerRadius))
                    .padding(ThemeCardConstants.imageInset)
            }
    }

    @ViewBuilder
    private var thumbnailImage: some View {
        if let thumbnail {
            Color.clear.overlay {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            }
        } else {
            Color.clear
        }
    }
}

struct NewThemeCardView: View {
    private enum Strings {
        static let newTheme = "New theme".localized()
        static let holdToDelete = "Hold a theme to delete it".localized()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeCardConstants.imageToTextSpacing) {
            RoundedRectangle(cornerRadius: ThemeCardConstants.cornerRadius)
                .strokeBorder(
                    Color.brandAccent,
                    style: StrokeStyle(lineWidth: ThemeCardConstants.dashLineWidth, dash: ThemeCardConstants.dash))
                .frame(maxHeight: .infinity)
                .overlay {
                    Image(systemName: "plus")
                        .font(.title.weight(.semibold))
                        .foregroundColor(.brandAccentForeground)
                }
            VStack(alignment: .leading, spacing: ThemeCardConstants.textSpacing) {
                Text(Strings.newTheme)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.brandAccentForeground)
                    .lineLimit(1)
                Text(Strings.holdToDelete)
                    .font(.footnote)
                    .foregroundColor(.secondaryText)
                    .lineLimit(2)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    HStack(alignment: .top, spacing: 16) {
        ThemeCardView(name: "Travel", detail: "24 hashtags", thumbnail: nil)
        NewThemeCardView()
    }
    .frame(height: 230)
    .padding()
    .background(Color.bgFillColor)
}
