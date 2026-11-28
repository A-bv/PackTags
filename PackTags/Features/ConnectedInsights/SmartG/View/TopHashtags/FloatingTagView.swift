import SwiftUI
import NeumorphicSwiftUI

/// How large a tag reads in the cloud, from how many posts use it compared with the
/// most used hashtag.
enum TagProminence: Equatable {
    case high
    case medium
    case low

    init(postCount: Int, topPostCount: Int) {
        guard topPostCount > 0 else {
            self = .low
            return
        }
        let share = Double(postCount) / Double(topPostCount)
        if share >= 2.0 / 3.0 {
            self = .high
        } else if share >= 1.0 / 3.0 {
            self = .medium
        } else {
            self = .low
        }
    }
}

/// A raised capsule holding a hashtag and its post count, drifting gently up and down.
/// The drift stops when Reduce Motion is on.
struct FloatingTagView: View {
    private enum Strings {
        static let copyHint = "Copies the hashtag".localized()
    }

    private enum Constants {
        static let contentSpacing: CGFloat = 5
        static let horizontalPadding: CGFloat = 12
        static let verticalPadding: CGFloat = 8
        static let driftAmplitude: CGFloat = 3
        static let shortestDrift: Double = 2.4
        static let driftDurationSpread: Double = 1.2
        static let longestStartDelay: Double = 1.2
    }

    let hashtag: RankedHashtag
    let prominence: TagProminence
    let seed: TagSeed
    let postCountText: String
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDriftingUp = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Constants.contentSpacing) {
                Text(hashtag.name)
                    .font(nameFont)
                    .foregroundColor(.brandAccent)
                Text("\(hashtag.postCount)")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, Constants.horizontalPadding)
            .padding(.vertical, Constants.verticalPadding)
            .background(Capsule().fill(Color.statsFillColor).neumorphicShadow())
        }
        .buttonStyle(.plain)
        .offset(y: driftOffset)
        .animation(driftAnimation, value: isDriftingUp)
        .onAppear { isDriftingUp = true }
        .accessibilityLabel(Text("\(hashtag.name), \(postCountText)"))
        .accessibilityHint(Text(Strings.copyHint))
    }
}

private extension FloatingTagView {
    var nameFont: Font {
        switch prominence {
        case .high: return .title3.weight(.bold)
        case .medium: return .headline
        case .low: return .subheadline.weight(.semibold)
        }
    }

    var driftOffset: CGFloat {
        guard !reduceMotion else { return 0 }
        return isDriftingUp ? -Constants.driftAmplitude : Constants.driftAmplitude
    }

    var driftAnimation: Animation? {
        guard !reduceMotion else { return nil }
        let duration = Constants.shortestDrift + seed.unit(3) * Constants.driftDurationSpread
        return .easeInOut(duration: duration)
            .repeatForever(autoreverses: true)
            .delay(seed.unit(4) * Constants.longestStartDelay)
    }
}
