import SwiftUI
import NeumorphicSwiftUI

struct OnboardingPicture: View {
    private enum Constants {
        static let cornerRadius: CGFloat = 24
        static let innerMargin: CGFloat = 24
        static let roomForTheShadow: CGFloat = 12
        static let dropHeight: CGFloat = 40
        static let timeBetweenLayers: TimeInterval = 0.2
    }

    let layers: [ImageResource]
    let isShown: Bool

    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    private var isInPlace: Bool { isShown || reducesMotion }

    var body: some View {
        ZStack {
            ForEach(Array(layers.enumerated()), id: \.offset) { position, layer in
                Image(layer)
                    .resizable()
                    .scaledToFit()
                    .offset(y: isInPlace ? 0 : -Constants.dropHeight)
                    .opacity(isInPlace ? 1 : 0)
                    .animation(.bouncy.delay(Double(position) * Constants.timeBetweenLayers), value: isInPlace)
            }
        }
        .padding(Constants.innerMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: Constants.cornerRadius)
                .fill(LinearGradient(.mphStart, .mphEnd))
                .neumorphicShadow()
                .neumorphicMetrics(.themeCard)
        }
        .padding(Constants.roomForTheShadow)
        .packTagsStyle()
    }
}

#Preview {
    OnboardingPicture(layers: [.resultsBackdrop, .resultsBars, .resultsTrend, .resultsPerson], isShown: true)
        .frame(width: 340, height: 272)
        .background(Color.bgFillColor)
}
