import UIKit

final class SettingsRowView: UIStackView {
    private enum Constants {
        static let iconSize: CGFloat = 40
        static let iconCornerRadius: CGFloat = 8
        static let symbolPointSize: CGFloat = 23
        static let spacing: CGFloat = 10
        static let horizontalMargin: CGFloat = 15
        static let verticalMargin: CGFloat = 6
    }

    private let iconView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "gearshape"))
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: Constants.symbolPointSize)
        imageView.tintColor = .white
        imageView.contentMode = .center
        imageView.layer.cornerRadius = Constants.iconCornerRadius
        return imageView
    }()

    private let textStack: UIStackView = {
        let stack = UIStackView()
        stack.spacing = Constants.spacing
        return stack
    }()

    private let label: UILabel = {
        let label = SettingsRowView.bodyLabel()
        label.numberOfLines = 0
        return label
    }()

    private let valueLabel: UILabel = {
        let label = SettingsRowView.bodyLabel()
        label.textColor = .secondaryLabel
        label.isHidden = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        return label
    }()

    private static func bodyLabel() -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        return label
    }

    init(in contentView: UIView) {
        super.init(frame: .zero)
        spacing = Constants.spacing
        alignment = .center
        addArrangedSubview(iconView)
        addArrangedSubview(textStack)
        textStack.addArrangedSubview(label)
        textStack.addArrangedSubview(valueLabel)
        fill(contentView)
        leaveTheFullWidthToVeryLargeText()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (row: SettingsRowView, _) in
            row.leaveTheFullWidthToVeryLargeText()
        }
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(title: String, iconBackgroundColor: UIColor) {
        label.text = title
        iconView.backgroundColor = iconBackgroundColor
    }

    func showValue(_ value: String) {
        valueLabel.text = value
        valueLabel.isHidden = false
    }

    private func leaveTheFullWidthToVeryLargeText() {
        let isTextVeryLarge = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        iconView.isHidden = isTextVeryLarge
        textStack.axis = isTextVeryLarge ? .vertical : .horizontal
    }

    private func fill(_ contentView: UIView) {
        translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(self)
        let iconHeight = iconView.heightAnchor.constraint(equalToConstant: Constants.iconSize)
        iconHeight.priority = .defaultHigh
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: contentView.topAnchor, constant: Constants.verticalMargin),
            bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Constants.verticalMargin),
            leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Constants.horizontalMargin),
            trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Constants.horizontalMargin),
            iconView.widthAnchor.constraint(equalToConstant: Constants.iconSize),
            iconHeight
        ])
    }
}
