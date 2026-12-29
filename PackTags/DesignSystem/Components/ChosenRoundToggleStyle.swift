import SwiftUI
import NeumorphicSwiftUI

struct ChosenRoundToggleStyle: ToggleStyle {
    private enum Constants {
        static let edge: CGFloat = 5
        static let ringWidth: CGFloat = 2.5
        static let depth: CGFloat = 2
        static let shadowRadius: CGFloat = 2.5
    }

    @ViewBuilder func makeBody(configuration: Configuration) -> some View {
        if configuration.isOn {
            Button { configuration.isOn.toggle() } label: {
                configuration.label
                    .padding(Constants.edge)
                    .neumorphicInnerShadow(in: Circle(), depth: Constants.depth, radius: Constants.shadowRadius)
                    .overlay(Circle().stroke(Color.brandAccentForeground, lineWidth: Constants.ringWidth))
                    .contentShape(Circle())
                    .padding(Constants.edge)
            }
            .buttonStyle(.plain)
        } else {
            NeumorphicToggleStyle().makeBody(configuration: configuration)
        }
    }
}
