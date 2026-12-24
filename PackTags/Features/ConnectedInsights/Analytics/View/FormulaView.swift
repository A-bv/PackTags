import SwiftUI

struct FormulaView: View {
    let parts: [FormulaPart]

    private enum Constants {
        static let partSeparator = "  "
    }

    var body: some View {
        parts.enumerated().reduce(Text("")) { formula, element in
            let (index, part) = element
            let separator = index == 0 ? Text("") : Text(Constants.partSeparator)
            return formula + separator + text(for: part)
        }
        .font(.subheadline.weight(.semibold))
        .imageScale(.small)
    }

    private func text(for part: FormulaPart) -> Text {
        switch part.kind {
        case .term:
            return Text(part.text).foregroundColor(Color(UIColor.label))
        case .operation:
            return Text(part.text).foregroundColor(.secondaryText)
        case .icon(let systemImageName):
            return Text(Image(systemName: systemImageName)).foregroundColor(Color(UIColor.label))
        }
    }
}

#Preview {
    FormulaView(parts: FormulaPart.icons(adding: [("likes", "suit.heart.fill"), ("comments", "text.bubble.fill")]))
        .padding()
        .background(Color.bgFillColor)
}
