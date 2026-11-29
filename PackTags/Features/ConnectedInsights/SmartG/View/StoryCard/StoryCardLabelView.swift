import SwiftUI

struct StoryCardLabelView: View {
    let comments: String?
    let likes: String?
    let hashtagCount: String?

    var body: some View {
        HStack {
            label(icon: "text.bubble.fill", text: comments)
            label(icon: "suit.heart.fill", text: likes)
            label(icon: "number.circle.fill", text: hashtagCount)
        }
        .foregroundColor(.white)
    }

    @ViewBuilder
    private func label(icon: String, text: String?) -> some View {
        if let text {
            Image(systemName: icon)
            Text(text)
                .font(.caption.weight(.semibold))
        }
    }
}

#Preview {
    StoryCardLabelView(comments: "12", likes: "340", hashtagCount: nil)
        .padding()
        .background(.black)
}
