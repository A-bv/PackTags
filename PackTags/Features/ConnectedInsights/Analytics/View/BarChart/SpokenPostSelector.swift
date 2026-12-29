import SwiftUI

struct SpokenPostSelector: View {
    let name: String
    let selectedPost: String
    let postIdsOldestToLatest: [Int]
    let selectedPostId: Int
    let barsFrame: CGRect
    let spokenPosition: (Int) -> String
    @Binding var isChoosing: Bool
    let isBesideTheSelectedPost: (Int) -> Bool
    let onSelect: (Int) -> Void
    let onConfirm: () -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @AccessibilityFocusState private var focusedPostId: Int?
    @State private var isOpen = false

    var body: some View {
        Group {
            if isOpen {
                posts
            } else {
                closedSelector
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(isVoiceOverOn)
    }

    private var closedSelector: some View {
        Button(action: enter) { touchArea }
            .accessibilityLabel(name)
            .accessibilityValue(selectedPost)
    }

    private var posts: some View {
        HStack(spacing: 0) {
            ForEach(postIdsOldestToLatest, id: \.self) { id in
                Button { confirm(id) } label: { touchArea }
                    .accessibilityLabel(spokenPosition(id))
                    .accessibilityRemoveTraits(.isButton)
                    .accessibilityFocused($focusedPostId, equals: id)
            }
        }
        .frame(width: barsFrame.width)
        .padding(.leading, barsFrame.minX)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { [selectedPostId] in
            await VoiceOver.waitForTheNewElements()
            focusedPostId = selectedPostId
        }
        .onChange(of: focusedPostId) { _, id in
            if let id { follow(focusOn: id) }
        }
    }

    private var touchArea: some View {
        Color.clear.contentShape(Rectangle())
    }

    private func follow(focusOn id: Int) {
        if isBesideTheSelectedPost(id) {
            onSelect(id)
        } else {
            focusedPostId = selectedPostId
        }
    }

    private func enter() {
        isOpen = true
        isChoosing = true
    }

    private func confirm(_ id: Int) {
        onSelect(id)
        isChoosing = false
        Task { await moveToTheResultThenClose() }
    }

    private func moveToTheResultThenClose() async {
        await VoiceOver.waitForTheNewElements()
        onConfirm()
        await VoiceOver.waitForTheNewElements()
        isOpen = false
    }
}
