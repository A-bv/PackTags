import UIKit

final class SettingsSwitchCell: UITableViewCell, ReusableCellProtocol {
    private var onToggle: ((Bool) -> Void)?

    private lazy var row = SettingsRowView(in: contentView)

    private let mySwitch: UISwitch = {
        let mySwitch = UISwitch(frame: .zero)
        mySwitch.onTintColor = .systemGreen
        return mySwitch
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryView = mySwitch
        isAccessibilityElement = true
        accessibilityTraits = .button
        mySwitch.addTarget(self, action: #selector(valueChanged), for: .valueChanged)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onToggle = nil
    }

    func configure(with model: SettingsSwitchOptionModel) {
        row.configure(title: model.title, iconBackgroundColor: model.iconBackgroundColor)
        mySwitch.isOn = model.isOn
        accessibilityLabel = model.title
        onToggle = model.onToggle
        updateSpokenState()
    }

    override func accessibilityActivate() -> Bool {
        mySwitch.setOn(!mySwitch.isOn, animated: true)
        valueChanged()
        return true
    }

    @objc private func valueChanged() {
        updateSpokenState()
        onToggle?(mySwitch.isOn)
    }

    private func updateSpokenState() {
        accessibilityValue = VoiceOver.state(isOn: mySwitch.isOn)
    }
}
