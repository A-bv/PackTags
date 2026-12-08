import SwiftUI
import NeumorphicSwiftUI

struct SmartGExplainerView: View {
    private enum Strings {
        static let searchStep = "Search a hashtag you want to post under".localized()
        static let readStep = "See the hashtags its best posts use, the most used shown biggest".localized()
        static let copyStep = "Keep the ones you like and copy them in one tap".localized()
    }

    private enum Constants {
        static let stepSpacing: CGFloat = 18
        static let iconWidth: CGFloat = 28
        static let wellPadding: CGFloat = 20
        static let wellCornerRadius: CGFloat = 22
        static let wellDepth: CGFloat = 9
        static let wellShadowRadius: CGFloat = 9
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.stepSpacing) {
            step(Strings.searchStep, systemImage: "magnifyingglass")
            step(Strings.readStep, systemImage: "textformat.size")
            step(Strings.copyStep, systemImage: "doc.on.doc")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Constants.wellPadding)
        .neumorphicInnerShadow(
            in: RoundedRectangle(cornerRadius: Constants.wellCornerRadius),
            depth: Constants.wellDepth,
            radius: Constants.wellShadowRadius)
        .padding(.horizontal, SmartGLayout.screenMargin)
    }

    private func step(_ text: String, systemImage: String) -> some View {
        Label {
            Text(text)
                .foregroundColor(Color(UIColor.label))
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: systemImage)
                .foregroundColor(.brandAccent)
                .frame(width: Constants.iconWidth)
        }
        .font(.subheadline)
    }
}

#Preview {
    SmartGExplainerView()
        .padding(.vertical)
        .background(Color.bgFillColor)
}
