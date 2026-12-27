import SwiftUI
import NeumorphicSwiftUI

struct CircleSymbolButton: View {
    private enum Constants {
        static let labelDiameter: CGFloat = 28
    }

    let systemName: String
    let color: Color
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body.weight(.semibold))
                .foregroundColor(color)
                .frame(width: Constants.labelDiameter, height: Constants.labelDiameter)
                .dynamicTypeSize(...DynamicTypeSize.largestForASymbolInACircle)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .neumorphicMetrics(.circleButton)
        .accessibilityLabel(Text(accessibilityLabel))
    }
}
