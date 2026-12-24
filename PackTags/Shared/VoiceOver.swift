import SwiftUI

@MainActor
enum VoiceOver {
    private enum Strings {
        static let isOn = "On".localized()
        static let isOff = "Off".localized()
    }

    static func state(isOn: Bool) -> String {
        isOn ? Strings.isOn : Strings.isOff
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
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
