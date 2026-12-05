import SwiftUI
import NeumorphicSwiftUI

struct RecentSearchesView: View {
    private enum Strings {
        static let title = "Recent searches".localized()
        static let daysLeftInQuota = "days left in the quota".localized()
        static let searchAgainHint = "Searches this hashtag again".localized()
    }

    private enum Constants {
        static let sectionSpacing: CGFloat = 4
        static let chipSpacing: CGFloat = 12
        static let chipContentSpacing: CGFloat = 6
        static let chipHorizontalPadding: CGFloat = 10
        static let chipVerticalPadding: CGFloat = 4
        static let roomForChipShadows: CGFloat = 10
    }

    let rows: [RecentSearchRow]
    let onSearchAgain: (RecentSearchRow) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.sectionSpacing) {
            HStack(alignment: .firstTextBaseline) {
                Text(Strings.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(Color(UIColor.label))
                Spacer()
                Text(Strings.daysLeftInQuota)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Constants.chipSpacing) {
                    ForEach(rows) { row in
                        chip(for: row)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, Constants.roomForChipShadows)
            }
            .scrollClipDisabled()
        }
    }

    private func chip(for row: RecentSearchRow) -> some View {
        Button {
            onSearchAgain(row)
        } label: {
            HStack(spacing: Constants.chipContentSpacing) {
                Text(row.hashtag)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.brandAccent)
                Text(row.shortTimeLeft)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, Constants.chipHorizontalPadding)
            .padding(.vertical, Constants.chipVerticalPadding)
        }
        .buttonStyle(NeumorphicButtonStyle())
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
    .background(Color.bgFillColor)
}
