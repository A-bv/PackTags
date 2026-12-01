import SwiftUI

struct StoryCardCarouselView: View {
    private enum Constants {
        static let interMediasPadding: CGFloat = 20
        static let leadingPadding: CGFloat = 20
        static let bottomPadding: CGFloat = 8
        static let cardWidthToHeightRatio: CGFloat = 0.86
        static let shortestCardHeight: CGFloat = 110
        static let tallestCardHeight: CGFloat = 220
        static let cardCornerRadius: CGFloat = 12
    }

    let cards: [HashtagPostCard]

    var body: some View {
        GeometryReader { available in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Constants.interMediasPadding) {
                    ForEach(cards) { card in
                        StoryCardView(
                            card: card,
                            cardWidth: available.size.height * Constants.cardWidthToHeightRatio,
                            cardHeight: available.size.height,
                            cardCornerRadius: Constants.cardCornerRadius)
                    }
                }
            }
        }
        .frame(
            minHeight: Constants.shortestCardHeight,
            idealHeight: Constants.shortestCardHeight,
            maxHeight: Constants.tallestCardHeight)
        .padding(.leading, Constants.leadingPadding)
        .padding(.bottom, Constants.bottomPadding)
    }
}

#Preview {
    StoryCardCarouselView(cards: [
        HashtagPostCard(
            id: 0,
            imageURL: URL(string: "https://picsum.photos/300/500")!,
            likes: "340",
            comments: "12",
            hashtagCount: "8")
    ])
}
