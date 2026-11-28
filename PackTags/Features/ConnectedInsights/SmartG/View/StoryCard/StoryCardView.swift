import SwiftUI

struct StoryCardView: View {
    private enum Strings {
        static let loading3Dots = "Loading...".localized()
    }

    let card: HashtagPostCard
    let cardWidth: CGFloat
    let cardHeight: CGFloat
    let cardCornerRadius: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            postImage
                .aspectRatio(contentMode: .fill)
                .frame(width: cardWidth, height: cardHeight)
                .clipShape(RoundedRectangle(cornerRadius: cardCornerRadius))

            StoryCardLabelView(
                comments: card.comments,
                likes: card.likes,
                hashtagCount: card.hashtagCount)
            .padding()
        }
    }

    private var postImage: some View {
        CachedAsyncImage(url: card.imageURL) {
            Text(Strings.loading3Dots)
        }
    }
}

#Preview {
    StoryCardView(
        card: HashtagPostCard(
            id: 0,
            imageURL: URL(string: "https://picsum.photos/300/500")!,
            likes: "340",
            comments: "12",
            hashtagCount: "8"),
        cardWidth: 250,
        cardHeight: 400,
        cardCornerRadius: 20)
}
