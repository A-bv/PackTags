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

    @Test func settingsSwitchCell_readsAsAButtonWithItsState_andTogglesOnActivation() {
        var reported: Bool?
        let cell = SettingsSwitchCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: SettingsSwitchOptionModel(
            title: "Save & shuffle",
            iconBackgroundColor: .systemBlue,
            isOn: true,
            onToggle: { reported = $0 }))

        #expect(cell.isAccessibilityElement)
        #expect(cell.accessibilityTraits == .button)
        #expect(cell.accessibilityLabel == "Save & shuffle")
        #expect(cell.accessibilityValue == "On")

        #expect(cell.accessibilityActivate())

        #expect(cell.accessibilityValue == "Off")
        #expect(reported == false)
    }

    @Test func settingsStepperCell_speaksItsValueAndChangesItWithinItsRange() {
        var saved: [Int] = []
        let cell = SettingsStepperCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: SettingsStepperOptionModel(
            title: "Quantity", iconBackgroundColor: .systemPink, value: 29, range: 5...30, onChange: { saved.append($0) }))

        #expect(cell.accessibilityLabel == "Quantity")
        #expect(cell.accessibilityValue == "29")
        #expect(cell.accessibilityTraits.contains(.adjustable))

        cell.accessibilityIncrement()
        cell.accessibilityIncrement()
        #expect(cell.accessibilityValue == "30")

        cell.accessibilityDecrement()
        #expect(cell.accessibilityValue == "29")
        #expect(saved.last == 29)
    }

    @Test func settingsStepperCell_savesTheQuantityTappedOnItsButtons() throws {
        var saved: Int?
        let cell = SettingsStepperCell(style: .default, reuseIdentifier: nil)
        cell.configure(with: SettingsStepperOptionModel(
            title: "Quantity", iconBackgroundColor: .systemPink, value: 10, range: 5...30, onChange: { saved = $0 }))
        let stepper = try #require(cell.accessoryView as? UIStepper)

        stepper.value = 11
        stepper.sendActions(for: .valueChanged)

        #expect(saved == 11)
        #expect(cell.accessibilityValue == "11")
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
