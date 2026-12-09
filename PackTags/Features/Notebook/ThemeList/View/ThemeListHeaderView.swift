import SwiftUI
import NeumorphicSwiftUI

struct ThemeListHeaderView: View {
    private enum Strings {
        static let appName = "PackTags"
        static let settings = "Settings".localized()
        static let smartHashtags = "Smart Hashtags".localized()
        static let analytics = "Analytics".localized()
    }

    private enum Constants {
        static let titleSpacing: CGFloat = 10
        static let horizontalMargin: CGFloat = 20
        static let verticalMargin: CGFloat = 10
        static let largestTextSizeFittingTheTray = DynamicTypeSize.xxxLarge
        static let smallestTitleScale: CGFloat = 0.75
    }

    let onSettings: () -> Void
    let onSmartHashtags: () -> Void
    let onAnalytics: () -> Void

    var body: some View {
        HStack(spacing: Constants.titleSpacing) {
            RaisedEmblem(imageName: "logo")
                .accessibilityHidden(true)
            Text(Strings.appName)
                .font(.title3.weight(.bold))
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(Constants.smallestTitleScale)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            RoundActionTray {
                RoundActionTrayButton(systemName: "number", label: Strings.smartHashtags, action: onSmartHashtags)
                RoundActionTrayButton(systemName: "chart.line.uptrend.xyaxis", label: Strings.analytics, action: onAnalytics)
                RoundActionTrayButton(systemName: "gearshape.fill", label: Strings.settings, action: onSettings)
            }
        }
        .padding(.horizontal, Constants.horizontalMargin)
        .padding(.vertical, Constants.verticalMargin)
        .dynamicTypeSize(...Constants.largestTextSizeFittingTheTray)
    }
}

#Preview {
    ThemeListHeaderView(onSettings: {}, onSmartHashtags: {}, onAnalytics: {})
        .background(Color.bgFillColor)
}
