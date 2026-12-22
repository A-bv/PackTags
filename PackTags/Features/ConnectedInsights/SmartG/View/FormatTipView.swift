import SwiftUI

struct FormatTipView: View {
    let tip: FormatTip

    var body: some View {
        Label {
            Text(tip.text)
                .foregroundColor(.secondaryText)
        } icon: {
            Image(systemName: tip.systemImageName)
                .foregroundColor(.brandAccentForeground)
                .accessibilityHidden(true)
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SmartGLayout.screenMargin)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    FormatTipView(tip: FormatTip(text: "Videos lead the top posts", systemImageName: "play.rectangle"))
        .padding(.vertical)
        .background(Color.bgFillColor)
}
