import SwiftUI

final class SheetHostingController<Content: View>: UIHostingController<Content> {
    override func accessibilityPerformEscape() -> Bool {
        dismiss(animated: true)
        return true
    }
}
