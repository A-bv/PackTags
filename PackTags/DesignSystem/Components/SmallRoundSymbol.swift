import SwiftUI

struct SmallRoundSymbol: View {
    private enum Constants {
        static let diameter: CGFloat = 24
    }

    let systemName: String
    var isEnabled = true

    var body: some View {
        Image(systemName: systemName)
            .font(.footnote.weight(.bold))
            .foregroundColor(isEnabled ? .brandAccentForeground : .secondaryText)
            .frame(width: Constants.diameter, height: Constants.diameter)
            .dynamicTypeSize(...DynamicTypeSize.largestForASymbolInACircle)
    }
}
