import SwiftUI

struct StoryCardCarouselView: View {
    private enum Constants {
        static let interMediasPadding: CGFloat = 20
        static let leadingPadding: CGFloat = 20
        static let bottomPadding: CGFloat = 20
        static let cardWidth: CGFloat = 190
        static let cardHeight: CGFloat = 220
        static let cardCornerRadius: CGFloat = 12
    }

    let cards: [HashtagPostCard]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Constants.interMediasPadding) {
                ForEach(cards) { card in
                    StoryCardView(
                        card: card,
                        cardWidth: Constants.cardWidth,
                        cardHeight: Constants.cardHeight,
                        cardCornerRadius: Constants.cardCornerRadius)
                }
            }
        }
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
