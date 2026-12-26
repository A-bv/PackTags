import SwiftUI

struct SmartGHeaderView: View {
    private enum Strings {
        static let smartHashtags = "Smart Hashtags".localized()
        static let hashtagsPageSearch = "Hashtag page search".localized()
        static let close = "Close".localized()
    }

    private enum Constants {
        static let titleSpacing: CGFloat = 5
    }

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Constants.titleSpacing) {
                Text(Strings.smartHashtags)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(Color(UIColor.label))
                    .accessibilityAddTraits(.isHeader)
                Text(Strings.hashtagsPageSearch)
                    .font(.subheadline)
                    .foregroundColor(.secondaryText)
            }
            Spacer()
            CircleCloseButton(accessibilityLabel: Strings.close) { dismiss() }
        }
        .padding(.horizontal, SmartGLayout.screenMargin)
        .padding(.top)
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    SmartGHeaderView()
        .background(Color.bgFillColor)
}
