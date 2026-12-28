import SwiftUI

struct SmartGHeaderView: View {
    private enum Strings {
        static let smartHashtags = "Smart Hashtags".localized()
        static let hashtagsPageSearch = "Hashtag page search".localized()
        static let close = "Close".localized()
    }

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScreenHeader(title: Strings.smartHashtags, subtitle: Strings.hashtagsPageSearch) {
            EmptyView()
        } trailing: {
            CircleCloseButton(accessibilityLabel: Strings.close) { dismiss() }
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    SmartGHeaderView()
        .background(Color.bgFillColor)
}
