import SwiftUI

@MainActor
enum VoiceOver {
    private enum Strings {
        static let isOn = "On".localized()
        static let isOff = "Off".localized()
        static let hashtag = "hashtag "
    }

    static func state(isOn: Bool) -> String {
        isOn ? Strings.isOn : Strings.isOff
    }

    nonisolated static func readingHashtags(in text: String) -> String {
        text.replacingOccurrences(of: "#", with: Strings.hashtag)
    }

    static func waitForTheNewElements() async {
        try? await Task.sleep(for: .milliseconds(200))
    }

    static func announceAfterTheNewState(_ text: String) async {
        guard (try? await Task.sleep(for: .milliseconds(700))) != nil else { return }
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementsQueued = true
        AccessibilityNotification.Announcement(announcement).post()
    }

    static func announce(_ text: String) {
        var announcement = AttributedString(readingHashtags(in: text))
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}

extension View {
    func startingWithASpokenHeading(_ heading: String) -> some View {
        background {
            Color.clear
                .accessibilityElement()
                .accessibilityLabel(heading)
                .accessibilityAddTraits(.isHeader)
                .accessibilitySortPriority(1)
        }
        .accessibilityElement(children: .contain)
    }
}
