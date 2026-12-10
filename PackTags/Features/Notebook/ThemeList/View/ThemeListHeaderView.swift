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
        static let titleToTraySpacing: CGFloat = 12
        static let horizontalMargin: CGFloat = 20
        static let verticalMargin: CGFloat = 10
        static let largestTextSizeKeepingTheTrayBesideTheTitle = DynamicTypeSize.xLarge
    }

    let onSettings: () -> Void
    let onSmartHashtags: () -> Void
    let onAnalytics: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var putsTheTrayBelowTheTitle: Bool {
        dynamicTypeSize > Constants.largestTextSizeKeepingTheTrayBesideTheTitle
    }

    private var layout: AnyLayout {
        putsTheTrayBelowTheTitle
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Constants.titleToTraySpacing))
            : AnyLayout(HStackLayout(spacing: Constants.titleSpacing))
    }

    var body: some View {
        layout {
            HStack(spacing: Constants.titleSpacing) {
                RaisedEmblem(imageName: "logo")
                    .accessibilityHidden(true)
                Text(Strings.appName)
                    .font(.title3.weight(.bold))
                    .foregroundColor(.primary)
                    .accessibilityAddTraits(.isHeader)
            }
            if !putsTheTrayBelowTheTitle {
                Spacer(minLength: 0)
            }
            RoundActionTray {
                RoundActionTrayButton(systemName: "number", label: Strings.smartHashtags, action: onSmartHashtags)
                RoundActionTrayButton(systemName: "chart.line.uptrend.xyaxis", label: Strings.analytics, action: onAnalytics)
                RoundActionTrayButton(systemName: "gearshape.fill", label: Strings.settings, action: onSettings)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Constants.horizontalMargin)
        .padding(.vertical, Constants.verticalMargin)
    }
}

#Preview {
    ThemeListHeaderView(onSettings: {}, onSmartHashtags: {}, onAnalytics: {})
        .background(Color.bgFillColor)
}
