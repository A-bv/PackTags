import SwiftUI
import NeumorphicSwiftUI

struct RoundActionButtonStyle: ButtonStyle {
    private enum Constants {
        static let iconRoomInsideTheSlot: CGFloat = 5
        static let raisedButtonShadowRoom: CGFloat = 5
    }

    @Environment(\.isEnabled) private var isEnabled

    @ViewBuilder func makeBody(configuration: Configuration) -> some View {
        if isEnabled {
            NeumorphicButtonStyle().makeBody(configuration: configuration)
        } else {
            configuration.label
                .padding(Constants.iconRoomInsideTheSlot)
                .neumorphicInnerShadow(in: Circle())
                .padding(Constants.raisedButtonShadowRoom)
        }
    }
}
