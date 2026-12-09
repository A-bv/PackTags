import SwiftUI
import NeumorphicSwiftUI

struct RoundToggle: View {
    private enum Constants {
        static let captionSpacing: CGFloat = 4
    }

    let systemName: String
    let caption: String
    let isOn: Bool
    let onSelect: () -> Void

    var body: some View {
        VStack(spacing: Constants.captionSpacing) {
            Toggle(isOn: Binding(get: { isOn }, set: { _ in onSelect() })) {
                RoundActionIcon(systemName: systemName, isEnabled: isOn)
            }
            .toggleStyle(NeumorphicToggleStyle())
            .neumorphicMetrics(.roundActionButton)
            .accessibilityLabel(caption)
            RoundActionCaption(text: caption, isHighlighted: isOn)
                .lineLimit(1)
                .fixedSize()
                .accessibilityHidden(true)
        }
    }
}
