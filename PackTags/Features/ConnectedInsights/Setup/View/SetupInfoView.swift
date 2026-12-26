import SwiftUI

struct SetupInfoView: View {
    private enum Strings {
        // swiftlint:disable:next line_length
        static let intro = "Meta features are only available to Creator or Business Instagram accounts connected to a Facebook page.".localized()
        static let topLabel = "Creator or Business account:".localized()
        static let topText = "topTextViewText".localized()
        static let bottomLabel = "If you do not have a connected page:".localized()
        static let bottomText = "bottomTextViewText".localized()
        static let openInstagram = "Open Instagram".localized()
        static let close = "Close".localized()
        static let menu = "menu".localized()
    }

    private enum Constants {
        static let contentPadding: CGFloat = 28
        static let sectionSpacing: CGFloat = 40
        static let titleStepsSpacing: CGFloat = 14
        static let stepSpacing: CGFloat = 10
        static let iconSize: CGFloat = 30
        static let iconTitleSpacing: CGFloat = 8
        static let bulletTextSpacing: CGFloat = 10
        static let bulletSize: CGFloat = 5
        static let stepsIndent = iconSize + iconTitleSpacing
        static let smallestTapTarget: CGFloat = 44
    }

    private enum Links {
        static let app = "instagram://app"
        static let web = "https://instagram.com"
    }

    private enum SectionIcon {
        case instagram
        case facebook
    }

    let onClose: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    var body: some View {
        NavigationStack {
            ZStack {
                VisualEffectBlurView().ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
                        Text(Strings.intro)
                            .font(.subheadline)
                            .foregroundStyle(Color.secondaryText)
                        section(icon: .instagram, label: Strings.topLabel, text: Strings.topText)
                        section(icon: .facebook, label: Strings.bottomLabel, text: Strings.bottomText)
                    }
                    .padding(Constants.contentPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onClose) { Image(systemName: "xmark") }
                        .accessibilityLabel(Text(Strings.close))
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom) {
                openInstagramButton
            }
        }
    }

    private var openInstagramButton: some View {
        Button { ExternalLinkOpener.openAppURL(appURL: Links.app, webURL: Links.web) } label: {
            Text(Strings.openInstagram)
                .frame(maxWidth: .infinity, minHeight: Constants.smallestTapTarget)
                .contentShape(Rectangle())
        }
        .tint(Color(uiColor: .customPurple))
        .padding(.horizontal)
        .padding(.vertical, Constants.iconTitleSpacing)
        .background(.bar)
    }

    private func section(icon: SectionIcon, label: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: Constants.titleStepsSpacing) {
            HStack(spacing: Constants.iconTitleSpacing) {
                if !dynamicTypeSize.isAccessibilitySize {
                    sectionIcon(icon)
                        .accessibilityHidden(true)
                }
                Text(label)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: Constants.stepSpacing) {
                ForEach(steps(from: text), id: \.self) { step in
                    HStack(alignment: .firstTextBaseline, spacing: Constants.bulletTextSpacing) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: Constants.bulletSize))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        Text(step)
                            .font(.body)
                            .accessibilityLabel(spoken(step))
                    }
                }
            }
            .padding(.leading, dynamicTypeSize.isAccessibilitySize ? 0 : Constants.stepsIndent)
        }
    }

    @ViewBuilder
    private func sectionIcon(_ icon: SectionIcon) -> some View {
        switch icon {
        case .instagram:
            Image("igColor")
                .resizable()
                .frame(width: Constants.iconSize, height: Constants.iconSize)
        case .facebook:
            Image(systemName: "link")
                .font(.system(size: Constants.iconSize * 0.6))
                .foregroundStyle(.facebookBlue)
                .frame(width: Constants.iconSize, height: Constants.iconSize)
        }
    }

    private func spoken(_ step: String) -> String {
        isVoiceOverOn ? step.replacingOccurrences(of: "≡", with: Strings.menu) : step
    }

    private func steps(from text: String) -> [String] {
        text
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "⭑✶★• \t")) }
            .filter { !$0.isEmpty }
    }
}

#Preview {
    SetupInfoView(onClose: {})
}
