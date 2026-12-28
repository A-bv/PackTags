import SwiftUI
import UIKit
import NeumorphicSwiftUI

struct RoundBarButton: Identifiable {
    let systemName: String
    let accessibilityLabel: String
    let action: () -> Void

    var id: String { systemName }
}

extension UIBarButtonItem {
    static func glass(_ buttons: [RoundBarButton]) -> [UIBarButtonItem] {
        let items = buttons.reversed().map(glass)
        return Array(items.map { [$0] }.joined(separator: [.fixedSpace(0)]))
    }

    private static func glass(_ button: RoundBarButton) -> UIBarButtonItem {
        let item = UIBarButtonItem(
            image: UIImage(systemName: button.systemName),
            primaryAction: UIAction { _ in button.action() })
        item.accessibilityLabel = button.accessibilityLabel
        return item
    }

    static func round(_ buttons: [RoundBarButton]) -> UIBarButtonItem {
        let row = UIHostingConfiguration { RoundBarButtonRow(buttons: buttons) }
            .margins(.all, 0)
            .makeContentView()
        let item = UIBarButtonItem(customView: row)
        if #available(iOS 26.0, *) {
            item.hidesSharedBackground = true
        }
        return item
    }
}

private struct RoundBarButtonRow: View {
    let buttons: [RoundBarButton]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(buttons) { button in
                CircleSymbolButton(
                    systemName: button.systemName,
                    color: .brandAccentForeground,
                    accessibilityLabel: button.accessibilityLabel,
                    vibrates: false,
                    action: button.action)
                .accessibilityShowsLargeContentViewer {
                    Label(button.accessibilityLabel, systemImage: button.systemName)
                }
            }
        }
        .neumorphicTheme(.overAPhoto)
        .fontDesign(.rounded)
    }
}
