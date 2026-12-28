import SwiftUI
import NeumorphicSwiftUI

private enum RoundActionTrayConstants {
    static let bumpOverlap: CGFloat = -4
    static let edgeInset: CGFloat = 4
}

struct RoundActionTray<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        HStack(spacing: RoundActionTrayConstants.bumpOverlap) {
            content
        }
        .padding(RoundActionTrayConstants.edgeInset)
        .background(Capsule().fill(Color.statsFillColor).neumorphicShadow())
    }
}

struct RoundActionTrayButton: View {
    @ScaledMetric(relativeTo: .headline) private var iconDiameter: CGFloat = 24

    let systemName: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: vibrateAndAct) {
            Image(systemName: systemName)
                .font(.headline.weight(.semibold))
                .foregroundColor(.brandAccentForeground)
                .frame(width: iconDiameter, height: iconDiameter)
        }
        .buttonStyle(NeumorphicButtonStyle())
        .neumorphicMetrics(.trayBump)
        .accessibilityLabel(label)
    }

    private func vibrateAndAct() {
        Haptics.tap()
        action()
    }
}

#Preview {
    RoundActionTray {
        RoundActionTrayButton(systemName: "number", label: "Smart Hashtags") {}
        RoundActionTrayButton(systemName: "gearshape.fill", label: "Settings") {}
    }
    .padding()
    .background(Color.bgFillColor)
    .packTagsStyle()
}
