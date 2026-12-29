import SwiftUI

struct PostBarsView: View {
    let posts: [BarChartPostModel]
    let selectedPostId: Int
    let averageBarHeight: CGFloat
    let colors: [Color]
    let figures: [PostFigure]
    let spokenSelector: String
    let spokenSelectedPost: String
    let spokenPosition: (Int) -> String
    @Binding var isChoosingPost: Bool
    let onSlide: (CGFloat) -> Void
    let isBesideTheSelectedPost: (Int) -> Bool
    let onSelect: (Int) -> Void
    let onConfirm: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private enum Strings {
        static let tapABar = "Tap a bar".localized()
        static let figureSeparator = " · "
    }

    private enum Symbols {
        static let tap = "hand.tap"
    }

    private enum Constants {
        static let innerSpacing: CGFloat = 8
        static let hintSymbolSpacing: CGFloat = 4
        static let smallestTextScale: CGFloat = 0.8
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.innerSpacing) {
            BarChartView(
                posts: posts,
                selectedPostId: selectedPostId,
                colors: colors,
                averageBarHeight: averageBarHeight,
                onSlide: onSlide)
            figuresAndHint
        }
        .analyticsWell()
        .accessibilityHidden(true)
        .overlayPreferenceValue(BarsRowBounds.self) { barsRow in
            GeometryReader { well in
                postSelector(over: barsRow.map { well[$0] } ?? .zero)
            }
        }
    }
}

private extension PostBarsView {
    func postSelector(over barsFrame: CGRect) -> some View {
        SpokenPostSelector(
            name: spokenSelector,
            selectedPost: spokenSelectedPost,
            postIdsOldestToLatest: posts.map(\.id).reversed(),
            selectedPostId: selectedPostId,
            barsFrame: barsFrame,
            spokenPosition: spokenPosition,
            isChoosing: $isChoosingPost,
            isBesideTheSelectedPost: isBesideTheSelectedPost,
            onSelect: onSelect,
            onConfirm: onConfirm)
    }

    var figuresAndHint: some View {
        figuresLayout {
            figuresText
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: Constants.innerSpacing)
            }
            hint
        }
        .font(.footnote)
        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
        .minimumScaleFactor(Constants.smallestTextScale)
    }

    var figuresLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Constants.innerSpacing))
            : AnyLayout(HStackLayout())
    }

    var figuresText: Text {
        figures.enumerated().reduce(Text("")) { text, element in
            let (index, figure) = element
            let separator = index == 0 ? Text("") : Text(Strings.figureSeparator).foregroundColor(.secondaryText)
            let value = Text(figure.value).fontWeight(.semibold).monospacedDigit().foregroundColor(.titleText)
            let word = Text(" \(figure.word)").foregroundColor(.secondaryText)
            return text + separator + value + word
        }
    }

    var hint: some View {
        HStack(spacing: Constants.hintSymbolSpacing) {
            Image(systemName: Symbols.tap)
            Text(Strings.tapABar)
        }
        .foregroundColor(.secondaryText)
        .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: true)
    }
}
