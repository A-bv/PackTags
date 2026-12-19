import SwiftUI
import NeumorphicSwiftUI

struct CircleCloseButton: View {
    private enum Constants {
        static let labelDiameter: CGFloat = 28
    }

    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.body.weight(.semibold))
                .foregroundColor(.secondary)
                .frame(width: Constants.labelDiameter, height: Constants.labelDiameter)
                .dynamicTypeSize(...DynamicTypeSize.largestForASymbolInACircle)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .neumorphicMetrics(.circleButton)
        .accessibilityLabel(Text(accessibilityLabel))
    }
}

#Preview {
    CircleCloseButton(accessibilityLabel: "Close", action: {})
        .padding()
        .background(Color.bgFillColor)
}
