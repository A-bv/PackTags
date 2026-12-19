import UIKit

final class SettingsStepperCell: UITableViewCell, ReusableCellProtocol {
    private var onChange: ((Int) -> Void)?

    private lazy var row = SettingsRowView(in: contentView)

    private let stepper = UIStepper()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        accessoryView = stepper
        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        stepper.addTarget(self, action: #selector(valueChanged), for: .valueChanged)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onChange = nil
    }

    func configure(with model: SettingsStepperOptionModel) {
        row.configure(title: model.title, iconBackgroundColor: model.iconBackgroundColor)
        stepper.minimumValue = Double(model.range.lowerBound)
        stepper.maximumValue = Double(model.range.upperBound)
        stepper.value = Double(model.value)
        accessibilityLabel = model.title
        onChange = model.onChange
        showValue()
    }

    override func accessibilityIncrement() {
        step(by: stepper.stepValue)
    }

    override func accessibilityDecrement() {
        step(by: -stepper.stepValue)
    }

    private func step(by amount: Double) {
        stepper.value += amount
        valueChanged()
    }

    @objc private func valueChanged() {
        showValue()
        onChange?(Int(stepper.value))
    }

    private func showValue() {
        let value = String(Int(stepper.value))
        row.showValue(value)
        accessibilityValue = value
    }
}
