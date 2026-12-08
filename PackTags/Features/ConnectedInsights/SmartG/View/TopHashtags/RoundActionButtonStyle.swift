import SwiftUI
import NeumorphicSwiftUI

struct RoundActionButtonStyle: ButtonStyle {
    private enum Constants {
        static let recessedSlotInnerPadding: CGFloat = 10
    }

    @Environment(\.isEnabled) private var isEnabled

    @ViewBuilder func makeBody(configuration: Configuration) -> some View {
        if isEnabled {
            NeumorphicButtonStyle().makeBody(configuration: configuration)
        } else {
            configuration.label
                .padding(Constants.recessedSlotInnerPadding)
                .neumorphicInnerShadow(in: Circle())
        }
    }
}
