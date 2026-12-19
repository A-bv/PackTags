import Testing
import UIKit
@testable import PackTags

@MainActor
@Suite struct SettingsAccessibilityTests {

    @Test func settingsCell_readsAsAButtonLabeledWithItsTitle() {
        let cell = SettingsCell(style: .default, reuseIdentifier: nil)

        cell.configure(with: SettingsOptionModel(
            title: "Manage", iconBackgroundColor: .systemBlue, handler: {}))

        #expect(cell.isAccessibilityElement)
        #expect(cell.accessibilityLabel == "Manage")
        #expect(cell.accessibilityTraits.contains(.button))
    }

    @Test func settingsSwitchCell_exposesTheSwitchNamedByItsTitle() {
        let cell = SettingsSwitchCell(style: .default, reuseIdentifier: nil)

        cell.configure(with: SettingsSwitchOptionModel(
            title: "Save & shuffle", iconBackgroundColor: .systemGreen, isOn: true, onToggle: { _ in }))

        #expect(cell.isAccessibilityElement == false)
        let element = cell.accessibilityElements?.first as? UISwitch
        #expect(element?.accessibilityLabel == "Save & shuffle")
        #expect(element?.isOn == true)
    }

    // MARK: - Dynamic Type

    @Test func settingsRow_hidesItsIconOnlyAtAccessibilitySizes() throws {
        #expect(try icon(at: .extraExtraExtraLarge).isHidden == false)
        #expect(try icon(at: .accessibilityMedium).isHidden)
    }

    @Test func settingsRow_growsWithTheTextInsteadOfCuttingIt() {
        #expect(rowHeight(at: .large) == 52)
        #expect(rowHeight(at: .accessibilityExtraExtraExtraLarge) > 100)
    }

    private func rowView(at size: UIContentSizeCategory) -> (content: UIView, row: SettingsRowView) {
        let content = UIView()
        let row = SettingsRowView(in: content)
        row.traitOverrides.preferredContentSizeCategory = size
        row.configure(title: "A title on one line until it is very large", iconBackgroundColor: .systemBlue)
        row.updateTraitsIfNeeded()
        return (content, row)
    }

    private func icon(at size: UIContentSizeCategory) throws -> UIView {
        try #require(rowView(at: size).row.arrangedSubviews.first { $0 is UIImageView })
    }

    private func rowHeight(at size: UIContentSizeCategory) -> CGFloat {
        rowView(at: size).content.systemLayoutSizeFitting(
            CGSize(width: 402, height: 0),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel).height
    }
}
