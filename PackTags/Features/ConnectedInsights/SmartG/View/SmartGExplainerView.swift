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

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.stepSpacing) {
            step(Strings.searchStep, systemImage: "magnifyingglass")
            step(Strings.readStep, systemImage: "textformat.size")
            step(Strings.copyStep, systemImage: "doc.on.doc")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func step(_ text: String, systemImage: String) -> some View {
        Label {
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: systemImage)
                .frame(width: Constants.iconWidth)
        }
        .font(.subheadline)
        .foregroundColor(.secondary)
    }
}

#Preview {
    SmartGExplainerView()
        .padding()
        .background(Color.bgFillColor)
}
