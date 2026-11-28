import SwiftUI
import CoreData

struct SmartGSavedTagsView: View {
    private enum Strings {
        static let smartGSavedTagsFooter = "Instagram allows only 30 saved hashtags per week.".localized()
        static func savedHashtagCount(count: Int) -> String {
            String(format: "Saved: %d".localized(), count)
        }
        static let savedHashtagsHeadline = "Saved Hashtags".localized()
        static let close = "Close".localized()
        static func daysLeft(_ days: Int) -> String {
            switch days {
            case ...0: return "Expired".localized()
            case 1: return "1 day left".localized()
            default: return String(format: "%d days left".localized(), days)
            }
        }
    }

    private enum Constants {
        static let headerHeight: CGFloat = 50
        static let tintColor = Color.brandAccent
    }

    @Binding var isPresented: Bool
    /// Only the hashtags still inside Instagram's window, newest first, so the count
    /// matches what the weekly limit counts.
    @FetchRequest private var hashtags: FetchedResults<HashtagEntity>
    private let now: Date

    init(isPresented: Binding<Bool>, now: Date = Date()) {
        _isPresented = isPresented
        self.now = now
        _hashtags = FetchRequest(
            entity: HashtagEntity.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \HashtagEntity.addDate, ascending: false)],
            predicate: NSPredicate(format: "addDate > %@", SavedHashtagWindow.cutoff(now: now) as NSDate))
    }

    var body: some View {
        VStack {
            closeButton
            List {
                Section {
                    ForEach(hashtags, id: \.self) { hashtag in
                        makeCell(hashtag: hashtag)
                    }
                } header: {
                    header
                        .padding(.bottom)
                } footer: {
                    Text(Strings.smartGSavedTagsFooter)
                }
            }
            .environment(\.defaultMinListHeaderHeight, Constants.headerHeight)
        }
        .background(Color(UIColor.systemGroupedBackground))
    }
}

private extension SmartGSavedTagsView {
    var closeButton: some View {
        Button {
            isPresented = false
        } label: {
            Image(systemName: "chevron.down")
                .font(.system(size: 24))
                .foregroundColor(Constants.tintColor)
                .padding(.top)
        }
        .accessibilityLabel(Text(Strings.close))
    }

    var header: some View {
        VStack(alignment: .leading) {
            Text(Strings.savedHashtagsHeadline)
                .font(.headline)
                .foregroundColor(Constants.tintColor)

            Text(Strings.savedHashtagCount(count: hashtags.count))
                .font(.caption)
                .textCase(.lowercase)
        }
    }

    func makeCell(hashtag: HashtagEntity) -> SmartGSavedTagsCell? {
        guard let title = hashtag.title, let addDate = hashtag.addDate else { return nil }
        let daysLeft = SavedHashtagWindow.daysLeft(addedOn: addDate, now: now)
        return SmartGSavedTagsCell(title: title, date: Strings.daysLeft(daysLeft))
    }
}

#Preview {
    let persistence = PersistenceController(modelName: "SmartTags", inMemory: true)
    for title in ["Example Hashtag 1", "Example Hashtag 2", "Example Hashtag 3"] {
        let hashtag = HashtagEntity(context: persistence.viewContext)
        hashtag.title = title
        hashtag.addDate = Date()
    }
    return SmartGSavedTagsView(isPresented: .constant(true))
        .environment(\.managedObjectContext, persistence.viewContext)
}
