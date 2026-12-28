import UIKit

@MainActor
enum Haptics {
    private static let impact = UIImpactFeedbackGenerator(style: .medium)
    private static let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private static let selection = UISelectionFeedbackGenerator()
    private static let notification = UINotificationFeedbackGenerator()

    static func tap() {
        impact.impactOccurred()
    }

    static func tapLightly() {
        lightImpact.impactOccurred()
    }

    static func select() {
        selection.selectionChanged()
    }

    static func succeed() {
        notification.notificationOccurred(.success)
    }
}
