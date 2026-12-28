import SwiftUI

extension DynamicTypeSize {
    static let largestForASymbolInACircle = DynamicTypeSize.xxxLarge
}

struct RoundActionIcon: View {
    private enum Constants {
        static let diameter: CGFloat = 36
    }

    let systemName: String
    let isEnabled: Bool
    var color = Color.brandAccentForeground

    var body: some View {
        Image(systemName: systemName)
            .font(.title3.weight(.semibold))
            .foregroundColor(isEnabled ? color : .secondaryText)
            .frame(width: Constants.diameter, height: Constants.diameter)
            .dynamicTypeSize(...DynamicTypeSize.largestForASymbolInACircle)
    }
}

struct RoundActionCaption: View {
    static let spacingBelowTheButton: CGFloat = 4

    let text: String
    var isHighlighted = false

    var body: some View {
        Text(text)
            .font(.footnote)
            .fontWeight(isHighlighted ? .semibold : .regular)
            .foregroundColor(isHighlighted ? .brandAccentForeground : .secondaryText)
            .multilineTextAlignment(.center)
    }
}
