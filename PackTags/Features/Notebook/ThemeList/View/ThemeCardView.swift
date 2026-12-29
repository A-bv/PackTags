import SwiftUI
import NeumorphicSwiftUI

private enum ThemeCardConstants {
    static let cornerRadius: CGFloat = 24
    static let imageInset: CGFloat = 5
    static let imageCornerRadius: CGFloat = 19
    static let textSpacing: CGFloat = 2
    static let imageToTextSpacing: CGFloat = 8
    static let dash: [CGFloat] = [6, 5]
    static let dashLineWidth: CGFloat = 1.5
}

struct ThemeAction {
    let title: String
    let symbol: String
    let perform: () -> Void
}

struct ThemeCardView: View {
    let name: String
    let detail: String
    let thumbnail: UIImage?
    var actions: [ThemeAction] = []

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    static func captionHeight(compatibleWith traits: UITraitCollection) -> CGFloat {
        let nameLine = UIFont.preferredFont(forTextStyle: .callout, compatibleWith: traits).lineHeight
        let detailLine = UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: traits).lineHeight
        return ThemeCardConstants.imageToTextSpacing + nameLine + ThemeCardConstants.textSpacing + detailLine
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeCardConstants.imageToTextSpacing) {
            picture
            VStack(alignment: .leading, spacing: ThemeCardConstants.textSpacing) {
                Text(name)
                    .font(.callout.weight(.bold))
                    .foregroundColor(.titleText)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                    .accessibilityLabel(VoiceOver.readingHashtags(in: name))
                Text(detail)
                    .font(.footnote)
                    .foregroundColor(.secondaryText)
                    .lineLimit(1)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityActions {
            ForEach(actions, id: \.title) { action in
                Button(action.title, action: action.perform)
            }
        }
    }

    private var picture: some View {
        RoundedRectangle(cornerRadius: ThemeCardConstants.cornerRadius)
            .fill(LinearGradient(.mphStart, .mphEnd))
            .neumorphicShadow()
            .neumorphicMetrics(.themeCard)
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
                    .font(.callout.weight(.bold))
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
