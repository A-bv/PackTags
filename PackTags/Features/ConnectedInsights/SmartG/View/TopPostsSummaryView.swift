import SwiftUI
import NeumorphicSwiftUI

struct TopPostsSummaryView: View {
    private enum Strings {
        static let title = "Top posts at a glance".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 12
        static let cardSpacing: CGFloat = 12
        static let cardContentSpacing: CGFloat = 4
        static let cardPadding: CGFloat = 12
        static let cardCornerRadius: CGFloat = 15
    }

    let facts: [TopPostFact]

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
            Text(Strings.title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(Color(UIColor.label))
            HStack(spacing: Constants.cardSpacing) {
                ForEach(facts) { fact in
                    card(for: fact)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, SmartGLayout.screenMargin)
    }

    private func card(for fact: TopPostFact) -> some View {
        VStack(alignment: .leading, spacing: Constants.cardContentSpacing) {
            Image(systemName: fact.systemImageName)
                .font(.subheadline)
                .foregroundColor(.brandAccent)
            Text(fact.value)
                .font(.title3.weight(.bold))
                .foregroundColor(Color(UIColor.label))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(fact.label)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Constants.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: Constants.cardCornerRadius)
                .fill(Color.statsFillColor)
                .neumorphicShadow())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    TopPostsSummaryView(facts: [
        TopPostFact(id: "hashtags", label: "Hashtags per post", value: "5", systemImageName: "number"),
        TopPostFact(id: "likes", label: "Typical likes", value: "1.4K", systemImageName: "heart"),
        TopPostFact(id: "format", label: "Top format", value: "Videos", systemImageName: "play.rectangle")
    ])
    .padding(.vertical)
    .background(Color.bgFillColor)
}
