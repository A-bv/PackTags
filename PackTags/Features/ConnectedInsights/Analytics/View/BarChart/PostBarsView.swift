import SwiftUI

struct PostBarsView: View {
    let posts: [BarChartPostModel]
    let selectedPostId: Int
    let averageBarHeight: CGFloat
    let colors: [Color]
    let figures: [PostFigure]
    let spokenTapABar: String
    let spokenSelectThePost: String
    let spokenPosition: (Int) -> String
    let spokenValue: (BarChartPostModel) -> String
    let onSelect: (Int) -> Void
    let onSlide: (CGFloat) -> Void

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
                spokenSelectThePost: spokenSelectThePost,
                spokenPosition: spokenPosition,
                spokenValue: spokenValue,
                onSelect: onSelect,
                onSlide: onSlide)
            figuresAndHint
        }
        .analyticsWell()
        .accessibilityElement(children: .contain)
    }
}

private extension PostBarsView {
    var figuresAndHint: some View {
        HStack {
            figuresText
                .accessibilityHidden(true)
            Spacer(minLength: Constants.innerSpacing)
            hint
        }
        .font(.footnote)
        .lineLimit(1)
        .minimumScaleFactor(Constants.smallestTextScale)
    }

    var figuresText: Text {
        figures.enumerated().reduce(Text("")) { text, element in
            let (index, figure) = element
            let separator = index == 0 ? Text("") : Text(Strings.figureSeparator).foregroundColor(.secondary)
            let value = Text(figure.value).fontWeight(.semibold).monospacedDigit().foregroundColor(Color(UIColor.label))
            let word = Text(" \(figure.word)").foregroundColor(.secondary)
            return text + separator + value + word
        }
    }

    var hint: some View {
        HStack(spacing: Constants.hintSymbolSpacing) {
            Image(systemName: Symbols.tap)
            Text(Strings.tapABar)
        }
        .foregroundColor(.secondary)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenTapABar)
        .accessibilitySortPriority(1)
    }
}
