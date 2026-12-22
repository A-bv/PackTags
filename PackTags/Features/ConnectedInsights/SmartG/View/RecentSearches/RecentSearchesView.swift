import SwiftUI

struct RecentSearchesView: View {
    private enum Strings {
        static let searchAgainHint = "Searches this hashtag again".localized()
    }

    private enum Constants {
        static let chipSpacing: CGFloat = 10
        static let chipContentSpacing: CGFloat = 5
        static let chipHorizontalPadding: CGFloat = 12
        static let chipVerticalPadding: CGFloat = 7
        static let smallestTapTarget: CGFloat = 44
        static let chipFillOpacity: CGFloat = 0.12
    }

    let rows: [RecentSearchRow]
    let onSearchAgain: (RecentSearchRow) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Constants.chipSpacing) {
                ForEach(rows) { row in
                    chip(for: row)
                }
            }
        }
        .scrollClipDisabled()
    }

    private func chip(for row: RecentSearchRow) -> some View {
        Button {
            onSearchAgain(row)
        } label: {
            HStack(spacing: Constants.chipContentSpacing) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.caption2.weight(.semibold))
                Text(row.hashtag)
                    .font(.footnote.weight(.semibold))
                Text(row.shortTimeLeft)
                    .font(.caption2)
                    .foregroundColor(.secondaryText)
            }
            .foregroundColor(.brandAccentForeground)
            .padding(.horizontal, Constants.chipHorizontalPadding)
            .padding(.vertical, Constants.chipVerticalPadding)
            .background(Capsule().fill(Color.brandAccent.opacity(Constants.chipFillOpacity)))
            .frame(minHeight: Constants.smallestTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(row.hashtag), \(row.timeLeft)"))
        .accessibilityHint(Text(Strings.searchAgainHint))
    }
}

#Preview {
    RecentSearchesView(
        rows: [
            RecentSearchRow(title: "sunset", hashtag: "#sunset", shortTimeLeft: "7d", timeLeft: "7 days left"),
            RecentSearchRow(title: "#sea", hashtag: "#sea", shortTimeLeft: "6d", timeLeft: "6 days left")
        ],
        onSearchAgain: { _ in })
    .padding()
    .background(Color.bgFillColor)
}
