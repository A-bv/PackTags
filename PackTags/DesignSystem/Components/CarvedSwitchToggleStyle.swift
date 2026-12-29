import SwiftUI
import NeumorphicSwiftUI

struct CarvedSwitchToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { withAnimation(.snappy) { configuration.isOn.toggle() } } label: {
            HStack {
                configuration.label
                CarvedSwitch(isOn: configuration.isOn)
                    .padding(.trailing, RowButtonStyle.shadowRoom)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

private struct CarvedSwitch: View {
    private enum Constants {
        static let width: CGFloat = 52
        static let height: CGFloat = 30
        static let knobMargin: CGFloat = 4
        static let markDiameter: CGFloat = 8
        static let depth: CGFloat = 3
        static let shadowRadius: CGFloat = 3
        static let knobShadowRadius: CGFloat = 2
        static let knobShadowOpacity = 0.25
    }

    let isOn: Bool

    var body: some View {
        groove
            .overlay(alignment: isOn ? .trailing : .leading) { knob }
            .frame(width: Constants.width, height: Constants.height)
    }

    private var groove: some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(LinearGradient.aurora) : AnyShapeStyle(.clear))
            .neumorphicInnerShadow(in: Capsule(), depth: Constants.depth, radius: Constants.shadowRadius)
    }

    private var knob: some View {
        Circle()
            .fill(isOn ? .white : Color.bgFillColor)
            .shadow(color: .black.opacity(Constants.knobShadowOpacity), radius: Constants.knobShadowRadius, y: 1)
            .overlay {
                if !isOn {
                    Circle()
                        .fill(Color.secondaryText)
                        .frame(width: Constants.markDiameter, height: Constants.markDiameter)
                }
            }
            .padding(Constants.knobMargin)
            .aspectRatio(1, contentMode: .fit)
    }
}
