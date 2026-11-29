import SwiftUI

struct FloatingTagView: View {
    private enum Strings {
        static let selectHint = "Selects the hashtag to copy".localized()
    }

    private enum Constants {
        static let contentSpacing: CGFloat = 5
        static let horizontalPadding: CGFloat = 12
        static let verticalPadding: CGFloat = 7
        static let unselectedFillOpacity: CGFloat = 0.12
    }

    let hashtag: CloudHashtag
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Constants.contentSpacing) {
                Text(hashtag.name)
                    .font(nameFont)
                    .foregroundColor(nameColor)
                Text("\(hashtag.postCount)")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(countColor)
            }
            .padding(.horizontal, Constants.horizontalPadding)
            .padding(.vertical, Constants.verticalPadding)
            .background(Capsule().fill(fillColor))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(hashtag.accessibilityLabel))
        .accessibilityHint(Text(Strings.selectHint))
        .accessibilityAddTraits(hashtag.isSelected ? .isSelected : [])
    }
}

private extension FloatingTagView {
    var nameFont: Font {
        switch hashtag.prominence {
        case .high: return .title3.weight(.bold)
        case .medium: return .headline
        case .low: return .subheadline.weight(.semibold)
        }
    }

    var fillColor: Color {
        hashtag.isSelected ? .brandAccent : Color.brandAccent.opacity(Constants.unselectedFillOpacity)
    }

    var nameColor: Color {
        hashtag.isSelected ? .white : .brandAccent
    }

    var countColor: Color {
        hashtag.isSelected ? .white : .secondary
    }
}
