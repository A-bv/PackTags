import SwiftUI

struct SmartGExplainerView: View {
    private enum Strings {
        static let searchStep = "Search a hashtag you want to post under".localized()
        static let readStep = "See the hashtags its best posts use, the most used shown biggest".localized()
        static let copyStep = "Keep the ones you like and copy them in one tap".localized()
    }

    private enum Constants {
        static let stepSpacing: CGFloat = 18
        static let iconWidth: CGFloat = 28
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.stepSpacing) {
            step(Strings.searchStep, systemImage: "magnifyingglass")
            step(Strings.readStep, systemImage: "textformat.size")
            step(Strings.copyStep, systemImage: "doc.on.doc")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func step(_ text: String, systemImage: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            if !dynamicTypeSize.isAccessibilitySize {
                Image(systemName: systemImage)
                    .frame(width: Constants.iconWidth)
                    .accessibilityHidden(true)
            }
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline)
        .foregroundColor(.secondaryText)
    }
}

#Preview {
    SmartGExplainerView()
        .padding()
        .background(Color.bgFillColor)
}
