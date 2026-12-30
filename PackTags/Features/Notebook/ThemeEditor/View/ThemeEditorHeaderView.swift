import SwiftUI
import NeumorphicSwiftUI

struct ThemeEditorTools {
    let select: () -> Void
    let shuffle: () -> Void
    let scanText: () -> Void
    let changeCover: () -> Void
    let rename: () -> Void
}

struct ThemeEditorHeaderView: View {
    private enum Strings {
        static let cancel = "Cancel".localized()
        static let save = "Save".localized()
        static let select = "Select".localized()
        static let selectHashtags = "Select hashtags".localized()
        static let shuffle = "Shuffle".localized()
        static let shuffleHashtags = "Shuffle hashtags".localized()
        static let scan = "Scan".localized()
        static let textRecognition = "Text Recognition".localized()
        static let cover = "Cover".localized()
        static let editPicture = "Edit picture".localized()
        static let rename = "Rename".localized()
        static let search = "Search".localized()
        static let editMenu = "Edit menu".localized()
        static let allYourHashtags = "All your hashtags".localized()
    }

    private enum Constants {
        static let toolSpacingWithVeryLargeText: CGFloat = 20
        static let toolsVerticalPadding: CGFloat = 4
        static let gapAboveTheText: CGFloat = 14
        static let toolSpacingInASingleRow: CGFloat = 10
        static let actionSpacing: CGFloat = 8
        static let smallestCaptionScale: CGFloat = 0.7
        static let largestSaveTextSize = DynamicTypeSize.accessibility2
    }

    let viewModel: ThemeEditorViewModel
    let onCancel: () -> Void
    let onSave: () -> Void
    let onSearch: () -> Void
    let tools: ThemeEditorTools

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var leavesRoomForTheText: Bool {
        dynamicTypeSize.isAccessibilitySize && (viewModel.isKeyboardOpen || viewModel.isSelectingHashtags)
    }

    private var isOnItsSide: Bool {
        verticalSizeClass == .compact
    }

    private var showsTools: Bool {
        !(leavesRoomForTheText && viewModel.isSearching)
    }

    var body: some View {
        VStack(spacing: 0) {
            if isOnItsSide {
                ViewThatFits(in: .horizontal) {
                    singleRow
                    titlesAboveTheTools
                }
            } else {
                titlesAboveTheTools
            }
            gapWithTheHeadingOfTheText
        }
        .background(Color.bgFillColor)
    }

    private var gapWithTheHeadingOfTheText: some View {
        Color.clear
            .frame(height: Constants.gapAboveTheText)
            .startingWithASpokenHeading(Strings.allYourHashtags)
    }

    private var singleRow: some View {
        header(showsTitles: !viewModel.isKeyboardOpen) {
            if showsTools {
                HStack(alignment: .top, spacing: Constants.toolSpacingInASingleRow) { toolButtons }
                    .fixedSize()
                    .startingWithASpokenHeading(Strings.editMenu)
            }
            actions
        }
    }

    private var titlesAboveTheTools: some View {
        VStack(spacing: Constants.toolsVerticalPadding) {
            header(showsTitles: !leavesRoomForTheText) { actions }
            if showsTools { toolbar.startingWithASpokenHeading(Strings.editMenu) }
        }
    }

    private func header(showsTitles: Bool, @ViewBuilder trailing: @escaping () -> some View) -> some View {
        ScreenHeader(
            title: viewModel.screenTitle,
            subtitle: viewModel.hashtagCountText,
            readsTitlesTogether: true,
            showsTitles: showsTitles,
            staysInOneRow: isOnItsSide,
            leading: { CircleCloseButton(accessibilityLabel: Strings.cancel, action: onCancel) },
            trailing: trailing)
    }

    private var actions: some View {
        HStack(spacing: Constants.actionSpacing) {
            if viewModel.offersSearch {
                CircleSymbolButton(
                    systemName: "magnifyingglass",
                    color: .brandAccentForeground,
                    accessibilityLabel: Strings.search,
                    action: onSearch)
            }
            AccentPillButton(title: Strings.save, action: onSave)
                .dynamicTypeSize(...Constants.largestSaveTextSize)
                .disabled(!viewModel.canSave)
        }
    }

    @ViewBuilder
    private var toolbar: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: Constants.toolSpacingWithVeryLargeText) { toolButtons }
                    .padding(.horizontal, ScreenLayout.margin)
            }
            .scrollClipDisabled()
        } else {
            HStack(alignment: .top, spacing: 0) { toolButtons }
                .padding(.horizontal, ScreenLayout.margin)
        }
    }

    @ViewBuilder
    private var toolButtons: some View {
        tool("hand.tap", Strings.select, spokenName: Strings.selectHashtags, action: tools.select)
        tool("shuffle", Strings.shuffle, spokenName: Strings.shuffleHashtags, action: tools.shuffle)
        tool("doc.text.viewfinder", Strings.scan, spokenName: Strings.textRecognition, action: tools.scanText)
        tool("photo", Strings.cover, spokenName: Strings.editPicture, action: tools.changeCover)
        tool("tag", Strings.rename, spokenName: Strings.rename, action: tools.rename)
    }

    private func tool(
        _ systemName: String,
        _ caption: String,
        spokenName: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: RoundActionCaption.spacingBelowTheButton) {
            Button {
                Haptics.tap()
                action()
            } label: {
                RoundActionIcon(systemName: systemName, isEnabled: !viewModel.isSelectingHashtags)
            }
            .buttonStyle(RoundActionButtonStyle())
            .neumorphicMetrics(.roundActionButton)
            .accessibilityLabel(spokenName)
            .accessibilityInputLabels([caption, spokenName])
            .accessibilityShowsLargeContentViewer {
                Label(caption, systemImage: systemName)
            }
            if !leavesRoomForTheText {
                RoundActionCaption(text: caption)
                    .lineLimit(1)
                    .minimumScaleFactor(Constants.smallestCaptionScale)
                    .accessibilityHidden(true)
            }
        }
        .disabled(viewModel.isSelectingHashtags)
        .frame(maxWidth: .infinity)
    }
}
