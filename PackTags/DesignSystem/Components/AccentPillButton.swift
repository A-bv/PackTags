import SwiftUI

struct AccentPillButton: View {
    private enum Constants {
        static let horizontalPadding: CGFloat = 18
        static let height: CGFloat = 40
        static let touchHeight: CGFloat = 44
        static let largestTextSize = DynamicTypeSize.accessibility2
        static let glowOpacity: CGFloat = 0.35
        static let glowRadius: CGFloat = 6
        static let glowDrop: CGFloat = 4
        static let pressedScale: CGFloat = 0.96
    }

    let title: String
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(isEnabled ? .white : .secondaryText)
                .dynamicTypeSize(...Constants.largestTextSize)
                .fixedSize()
                .padding(.horizontal, Constants.horizontalPadding)
                .frame(minHeight: Constants.height)
                .background(Capsule().fill(fill))
                .shadow(
                    color: isEnabled ? .brandAccent.opacity(Constants.glowOpacity) : .clear,
                    radius: Constants.glowRadius,
                    y: Constants.glowDrop)
                .frame(minHeight: Constants.touchHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressedInStyle(scale: Constants.pressedScale))
    }

    private var fill: AnyShapeStyle {
        isEnabled ? AnyShapeStyle(LinearGradient.aurora) : AnyShapeStyle(Color.brandAccent.opacity(0.12))
    }

    private struct PressedInStyle: ButtonStyle {
        let scale: CGFloat

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? scale : 1)
                .animation(.easeOut, value: configuration.isPressed)
        }
    }
}
