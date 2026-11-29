import SwiftUI

struct SmartGSavedTagsView: View {
    private enum Strings {
        static let weeklyLimitFooter = "Instagram allows only 30 saved hashtags per week.".localized()
        static let savedHashtagsHeadline = "Saved Hashtags".localized()
        static let close = "Close".localized()
    }

    private enum Constants {
        static let headerHeight: CGFloat = 50
        static let tintColor = Color.brandAccent
    }

    @Binding var isPresented: Bool
    @State private var viewModel: SavedHashtagsViewModel

    init(isPresented: Binding<Bool>, viewModel: SavedHashtagsViewModel) {
        _isPresented = isPresented
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack {
            closeButton
            List {
                Section {
                    ForEach(viewModel.rows) { row in
                        SmartGSavedTagsCell(title: row.title, timeLeft: row.timeLeft)
                    }
                } header: {
                    header
                        .padding(.bottom)
                } footer: {
                    Text(Strings.weeklyLimitFooter)
                }
            }
            .environment(\.defaultMinListHeaderHeight, Constants.headerHeight)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .onAppear { viewModel.load() }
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

            Text(viewModel.savedCountText)
                .font(.caption)
                .textCase(.lowercase)
        }
    }
}

#Preview {
    let repository = CoreDataHashtagRepository(
        context: PersistenceController(modelName: "SmartTags", inMemory: true).viewContext)
    ["#sea", "#sun", "#travel"].forEach(repository.recordSearch)
    return SmartGSavedTagsView(
        isPresented: .constant(true),
        viewModel: SavedHashtagsViewModel(repository: repository))
}
