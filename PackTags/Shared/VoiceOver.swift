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

    static func announce(_ text: String) {
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
