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
        static let driftAmplitude: CGFloat = 3
        static let shortestDriftDuration: Double = 2.4
        static let driftDurationSpread: Double = 1.2
        static let longestDriftStartDelay: Double = 1.2
    }

    let hashtag: CloudHashtag
    let seed: TagSeed
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDriftingUp = false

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
        .offset(y: driftOffset)
        .animation(driftAnimation, value: isDriftingUp)
        .onAppear { isDriftingUp = true }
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

    var driftOffset: CGFloat {
        guard !reduceMotion else { return 0 }
        return isDriftingUp ? -Constants.driftAmplitude : Constants.driftAmplitude
    }

    var driftAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return .easeInOut(duration: driftDuration)
            .repeatForever(autoreverses: true)
            .delay(driftStartDelay)
    }

    var driftDuration: Double {
        Constants.shortestDriftDuration + seed.fraction(channel: .driftDuration) * Constants.driftDurationSpread
    }

    var driftStartDelay: Double {
        seed.fraction(channel: .driftStartDelay) * Constants.longestDriftStartDelay
    }
}
