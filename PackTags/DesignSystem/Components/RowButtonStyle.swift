import SwiftUI
import NeumorphicSwiftUI

struct RowButtonStyle: ButtonStyle {
    private enum Constants {
        static let symbolPadding: CGFloat = 5
        static let shadowRoom: CGFloat = 5
    }

    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            SmallRoundSymbol(systemName: "chevron.right")
                .padding(Constants.symbolPadding)
                .background { roundSurface(isPressed: configuration.isPressed) }
                .padding(Constants.shadowRoom)
                .neumorphicMetrics(.smallRoundButton)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func roundSurface(isPressed: Bool) -> some View {
        if isPressed {
            Color.clear.neumorphicInnerShadow(in: Circle())
        } else {
            Circle()
                .fill(LinearGradient(colors: [.mphStart, .mphEnd], startPoint: .topLeading, endPoint: .bottomTrailing))
                .neumorphicShadow()
        }
    }
}
