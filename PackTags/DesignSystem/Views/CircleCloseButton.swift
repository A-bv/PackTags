import SwiftUI
import NeumorphicSwiftUI

/// The raised round close button of the connected-insights screens.
struct CircleCloseButton: View {
    private enum Constants {
        static let diameter: CGFloat = 40
    }

    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.body.weight(.semibold))
                .foregroundColor(.secondary)
                .frame(width: Constants.diameter, height: Constants.diameter)
                .background(Circle().fill(Color.statsFillColor).neumorphicShadow())
        }
        .accessibilityLabel(Text(accessibilityLabel))
    }
}

#Preview {
    CircleCloseButton(accessibilityLabel: "Close", action: {})
        .padding()
        .background(Color.bgFillColor)
}
