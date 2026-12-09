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

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeCardConstants.imageToTextSpacing) {
            picture
            VStack(alignment: .leading, spacing: ThemeCardConstants.textSpacing) {
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color(UIColor.label))
                Text(detail)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var picture: some View {
        RoundedRectangle(cornerRadius: ThemeCardConstants.cornerRadius)
            .fill(Color.statsFillColor)
            .neumorphicShadow()
            .aspectRatio(1, contentMode: .fit)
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
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeCardConstants.imageToTextSpacing) {
            RoundedRectangle(cornerRadius: ThemeCardConstants.cornerRadius)
                .strokeBorder(
                    Color.brandAccent,
                    style: StrokeStyle(lineWidth: ThemeCardConstants.dashLineWidth, dash: ThemeCardConstants.dash))
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(systemName: "plus")
                        .font(.title.weight(.semibold))
                        .foregroundColor(.brandAccent)
                }
            Text(Strings.newTheme)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.brandAccent)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    HStack(alignment: .top, spacing: 16) {
        ThemeCardView(name: "Travel", detail: "24 hashtags", thumbnail: nil)
        NewThemeCardView()
    }
    .padding()
    .background(Color.bgFillColor)
}
