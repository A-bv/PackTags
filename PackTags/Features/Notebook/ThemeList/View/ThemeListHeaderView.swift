import SwiftUI
import NeumorphicSwiftUI

struct ThemeListHeaderView: View {
    private enum Strings {
        static let settings = "Settings".localized()
        static let smartHashtags = "Smart Hashtags".localized()
        static let hashtags = "Hashtags".localized()
        static let analytics = "Analytics".localized()
    }

    private enum Constants {
        static let logoHeight: CGFloat = 40
        static let actionSpacing: CGFloat = 18
        static let captionSpacing: CGFloat = 4
        static let horizontalMargin: CGFloat = 20
        static let topMargin: CGFloat = 8
        static let bottomMargin: CGFloat = 8
        static let largestTextSizeFittingTheRoundButtons = DynamicTypeSize.xxxLarge
    }

    let onSettings: () -> Void
    let onSmartHashtags: () -> Void
    let onAnalytics: () -> Void

    var body: some View {
        HStack(alignment: .roundButtonCenter) {
            Image("logo")
                .resizable()
                .scaledToFit()
                .frame(height: Constants.logoHeight)
                .alignmentGuide(.roundButtonCenter) { $0[VerticalAlignment.center] }
                .accessibilityLabel("PackTags")
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: Constants.actionSpacing) {
                roundAction(systemName: "number", caption: Strings.hashtags, label: Strings.smartHashtags, action: onSmartHashtags)
                roundAction(systemName: "chart.line.uptrend.xyaxis", caption: Strings.analytics, label: Strings.analytics, action: onAnalytics)
                roundAction(systemName: "gearshape.fill", caption: Strings.settings, label: Strings.settings, action: onSettings)
            }
        }
        .padding(.horizontal, Constants.horizontalMargin)
        .padding(.top, Constants.topMargin)
        .padding(.bottom, Constants.bottomMargin)
        .dynamicTypeSize(...Constants.largestTextSizeFittingTheRoundButtons)
    }

    private func roundAction(systemName: String, caption: String, label: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: Constants.captionSpacing) {
            Button(action: action) {
                RoundActionIcon(systemName: systemName, isEnabled: true)
            }
            .buttonStyle(RoundActionButtonStyle())
            .neumorphicMetrics(.roundActionButton)
            .accessibilityLabel(label)
            .alignmentGuide(.roundButtonCenter) { $0[VerticalAlignment.center] }
            RoundActionCaption(text: caption)
                .lineLimit(1)
                .fixedSize()
        }
    }
}

private extension VerticalAlignment {
    private enum RoundButtonCenter: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat {
            context[VerticalAlignment.center]
        }
    }

    static let roundButtonCenter = VerticalAlignment(RoundButtonCenter.self)
}

#Preview {
    ThemeListHeaderView(onSettings: {}, onSmartHashtags: {}, onAnalytics: {})
        .background(Color.bgFillColor)
}
