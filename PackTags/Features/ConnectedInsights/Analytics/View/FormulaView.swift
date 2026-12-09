import SwiftUI

struct FormulaView: View {
    let parts: [FormulaPart]

    private enum Constants {
        static let partSpacing: CGFloat = 6
        static let rowSpacing: CGFloat = 5
    }

    var body: some View {
        WrappingRowsLayout(spacing: Constants.partSpacing, rowSpacing: Constants.rowSpacing) {
            ForEach(parts) { part in
                switch part.kind {
                case .term: termCell(part.text)
                case .operation: operationSymbol(part.text)
                case .icon(let systemImageName): icon(systemImageName, label: part.text)
                }
            }
        }
    }

    private func termCell(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundColor(.brandAccent)
            .lineLimit(1)
    }

    private func icon(_ systemImageName: String, label: String) -> some View {
        Image(systemName: systemImageName)
            .font(.subheadline)
            .foregroundColor(.brandAccent)
            .accessibilityLabel(label)
    }

    private func operationSymbol(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundColor(.secondary)
    }
}

#Preview {
    FormulaView(parts: FormulaPart.icons(adding: [("likes", "suit.heart.fill"), ("comments", "text.bubble.fill")]))
        .padding()
        .background(Color.bgFillColor)
}
