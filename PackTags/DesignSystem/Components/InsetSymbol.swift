import SwiftUI
import NeumorphicSwiftUI

struct InsetSymbol: View {
    private enum Constants {
        static let diameter: CGFloat = 34
        static let depth: CGFloat = 2
        static let shadowRadius: CGFloat = 3
    }

    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.brandAccentForeground)
            .frame(width: Constants.diameter, height: Constants.diameter)
            .neumorphicInnerShadow(in: Circle(), depth: Constants.depth, radius: Constants.shadowRadius)
            .dynamicTypeSize(...DynamicTypeSize.largestForASymbolInACircle)
            .accessibilityHidden(true)
    }
}
