import SwiftUI
import NeumorphicSwiftUI

struct SaveToThemeMenu: View {
    private enum Strings {
        static let addToTheme = "Add to a theme".localized()
    }

    let newThemeTitle: String
    let themes: [Theme]
    let title: (Theme) -> String
    let canSave: Bool
    let onSaveInNewTheme: () -> Void
    let onSave: (Theme) -> Void

    var body: some View {
        VStack(spacing: RoundActionCaption.spacingBelowTheButton) {
            Menu {
                Button(newThemeTitle, systemImage: "plus", action: onSaveInNewTheme)
                    .accessibilityLabel(VoiceOver.readingHashtags(in: newThemeTitle))
                Divider()
                ForEach(themes) { theme in
                    Button(title(theme)) { onSave(theme) }
                        .accessibilityLabel(VoiceOver.readingHashtags(in: title(theme)))
                }
            } label: {
                RoundActionIcon(systemName: "rectangle.stack.badge.plus", isEnabled: canSave)
            }
            .menuStyle(.button)
            .buttonStyle(RoundActionButtonStyle())
            .neumorphicMetrics(.roundActionButton)
            .disabled(!canSave)
            .accessibilityLabel(Strings.addToTheme)
            RoundActionCaption(text: Strings.addToTheme)
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    SaveToThemeMenu(
        newThemeTitle: "New theme #travel",
        themes: [],
        title: { $0.name ?? "" },
        canSave: true,
        onSaveInNewTheme: {},
        onSave: { _ in })
    .padding()
    .background(Color.bgFillColor)
}
