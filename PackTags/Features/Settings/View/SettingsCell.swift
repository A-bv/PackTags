import UIKit

final class SettingsCell: UITableViewCell, ReusableCellProtocol {
    private lazy var row = SettingsRowView(in: contentView)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        accessoryType = .disclosureIndicator
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with model: SettingsOptionModel) {
        row.configure(title: model.title, iconBackgroundColor: model.iconBackgroundColor)
        accessibilityLabel = model.title
    }
}
