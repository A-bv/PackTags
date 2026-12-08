import SwiftUI

struct FormulaView: View {
    let parts: [FormulaPart]

    private enum Constants {
        static let partSpacing: CGFloat = 6
        static let rowSpacing: CGFloat = 5
        static let termHorizontalPadding: CGFloat = 8
        static let termVerticalPadding: CGFloat = 3
        static let termFillOpacity: CGFloat = 0.12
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
            .font(.caption.weight(.semibold))
            .foregroundColor(.brandAccent)
            .lineLimit(1)
            .padding(.horizontal, Constants.termHorizontalPadding)
            .padding(.vertical, Constants.termVerticalPadding)
            .background(Capsule().fill(Color.brandAccent.opacity(Constants.termFillOpacity)))
    }

    private func icon(_ systemImageName: String, label: String) -> some View {
        Image(systemName: systemImageName)
            .font(.subheadline)
            .foregroundColor(.brandAccent)
            .accessibilityLabel(label)
    }

    private func operationSymbol(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundColor(.secondary)
    }
}

#Preview {
    FormulaView(parts: FormulaPart.icons(adding: [("likes", "suit.heart.fill"), ("comments", "text.bubble.fill")]))
        .padding()
        .background(Color.bgFillColor)
}
