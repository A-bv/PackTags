import SwiftUI

private enum Constants {
    static let sideSpacing: CGFloat = 12
    static let titleSpacing: CGFloat = 2
    static let smallestTitleScale: CGFloat = 0.6
    static let smallestSubtitleScale: CGFloat = 0.5
}

struct ScreenHeader<Leading: View, Trailing: View>: View {
    let title: String
    let subtitle: String
    var readsTitlesTogether = false
    var showsTitles = true
    var staysInOneRow = false
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if readsTitlesTogether {
            paddedContent.startingWithASpokenHeading(VoiceOver.readingHashtags(in: title) + ", " + subtitle)
        } else {
            paddedContent
        }
    }

    private var paddedContent: some View {
        content
            .padding(.horizontal, ScreenLayout.margin)
            .padding(.vertical, ScreenLayout.headerPadding)
    }

    private var stacksTheTitles: Bool {
        dynamicTypeSize.isAccessibilitySize && !staysInOneRow
    }

    @ViewBuilder
    private var content: some View {
        if stacksTheTitles {
            VStack(alignment: .leading, spacing: ScreenLayout.headerPadding) {
                HStack {
                    leading()
                    Spacer()
                    trailing()
                }
                if showsTitles { titles }
            }
        } else {
            HStack(spacing: Constants.sideSpacing) {
                if showsTitles {
                    leading()
                    titles
                } else {
                    leading()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                trailing()
            }
        }
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: Constants.titleSpacing) {
            Text(title)
                .font(.title.weight(.bold))
                .foregroundColor(.titleText)
                .minimumScaleFactor(Constants.smallestTitleScale)
                .accessibilityLabel(VoiceOver.readingHashtags(in: title))
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.subheadline.weight(.medium))
                .foregroundColor(.secondaryText)
                .minimumScaleFactor(Constants.smallestSubtitleScale)
        }
        .lineLimit(stacksTheTitles ? nil : 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(readsTitlesTogether)
    }
}
