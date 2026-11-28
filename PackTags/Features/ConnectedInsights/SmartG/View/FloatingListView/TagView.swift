import SwiftUI

struct TagView: View {
    private enum Strings {
        static let copyHint = "Copies the hashtag".localized()
    }

    let color: Color
    let index: Int
    let item: String
    @Binding var childSizes: [CGSize]
    let x: CGFloat
    let y: CGFloat
    let tagPadding: CGFloat
    let tagCornerRadius: CGFloat
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(item)
                .background(
                    GeometryReader { geometry in
                        Color.clear
                            .onAppear {
                                childSizes[index] = geometry.size
                            }
                    })
                .foregroundColor(.white)
                .font(.headline)
                .padding(tagPadding)
                .background(color)
                .cornerRadius(tagCornerRadius)
        }
        .accessibilityHint(Text(Strings.copyHint))
        .offset(x: x, y: y)
    }
}

#Preview {
    TagView(
        color: .brandAccent,
        index: 0,
        item: "#example",
        childSizes: .constant([.zero]),
        x: 0,
        y: 0,
        tagPadding: 10,
        tagCornerRadius: 10,
        onTap: {})
}
