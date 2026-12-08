import SwiftUI

struct SaveToThemeMenu: View {
    private enum Strings {
        static let saveToTheme = "Save to a theme".localized()
    }

    private enum Constants {
        static let labelHorizontalPadding: CGFloat = 12
        static let labelVerticalPadding: CGFloat = 8
    }

    let newThemeTitle: String
    let themes: [Theme]
    let title: (Theme) -> String
    let canSave: Bool
    let onSaveInNewTheme: () -> Void
    let onSave: (Theme) -> Void

    var body: some View {
        Menu {
            Button(newThemeTitle, systemImage: "plus", action: onSaveInNewTheme)
            Divider()
            ForEach(themes) { theme in
                Button(title(theme)) { onSave(theme) }
            }
        } label: {
            Image(systemName: "square.and.arrow.down")
                .font(.headline)
                .foregroundColor(canSave ? .brandAccent : .secondary)
                .padding(.horizontal, Constants.labelHorizontalPadding)
                .padding(.vertical, Constants.labelVerticalPadding)
        }
        .menuStyle(.button)
        .buttonStyle(CopyButtonStyle())
        .disabled(!canSave)
        .accessibilityLabel(Strings.saveToTheme)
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
