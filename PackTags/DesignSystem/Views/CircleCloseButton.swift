import SwiftUI

struct CircleCloseButton: View {
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        CircleSymbolButton(
            systemName: "xmark", color: .brandAccentForeground, accessibilityLabel: accessibilityLabel, action: action)
    }
}

#Preview {
    CircleCloseButton(accessibilityLabel: "Close", action: {})
        .padding()
        .background(Color.bgFillColor)
}
