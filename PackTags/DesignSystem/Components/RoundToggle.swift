import SwiftUI
import NeumorphicSwiftUI

struct RoundToggle: View {
    let systemName: String
    let caption: String
    let isOn: Bool
    var spokenHint = ""
    let onSelect: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private enum Constants {
        static let spacingBesideTheButton: CGFloat = 12
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(spacing: Constants.spacingBesideTheButton))
            : AnyLayout(VStackLayout(spacing: RoundActionCaption.spacingBelowTheButton))
    }

    var body: some View {
        layout {
            Toggle(isOn: Binding(get: { isOn }, set: { _ in onSelect() })) {
                RoundActionIcon(systemName: systemName, isEnabled: isOn)
            }
            .toggleStyle(NeumorphicToggleStyle())
            .neumorphicMetrics(.roundActionButton)
            .accessibilityLabel(caption)
            .accessibilityHint(spokenHint)
            RoundActionCaption(text: caption, isHighlighted: isOn)
                .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: true)
                .accessibilityHidden(true)
        }
    }
}
