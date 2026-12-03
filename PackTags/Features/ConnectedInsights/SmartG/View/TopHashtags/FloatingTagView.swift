import SwiftUI

struct FloatingTagView: View {
    private enum Strings {
        static let selectHint = "Selects the hashtag to copy".localized()
    }

    private enum Constants {
        static let padding: CGFloat = 10
        static let cornerRadius: CGFloat = 10
        static let unselectedFillOpacity: CGFloat = 0.7
        static let selectedBorderWidth: CGFloat = 2
    }

    let hashtag: CloudHashtag
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(hashtag.name)
                .font(.headline)
                .foregroundColor(textColor)
                .padding(Constants.padding)
                .background(shape.fill(fillColor))
                .overlay(shape.strokeBorder(Color.brandAccent, lineWidth: borderWidth))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(hashtag.accessibilityLabel))
        .accessibilityHint(Text(Strings.selectHint))
        .accessibilityAddTraits(hashtag.isSelected ? .isSelected : [])
    }
}

private extension FloatingTagView {
    var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Constants.cornerRadius)
    }

    var fillColor: Color {
        hashtag.isSelected ? .statsFillColor : Color.brandAccent.opacity(Constants.unselectedFillOpacity)
    }

    var textColor: Color {
        hashtag.isSelected ? .brandAccent : .white
    }

    var borderWidth: CGFloat {
        hashtag.isSelected ? Constants.selectedBorderWidth : 0
    }
}
