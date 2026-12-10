import SwiftUI
import NeumorphicSwiftUI

struct RoundToggle: View {
    let systemName: String
    let caption: String
    let isOn: Bool
    let onSelect: () -> Void

    var body: some View {
        VStack(spacing: RoundActionCaption.spacingBelowTheButton) {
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
