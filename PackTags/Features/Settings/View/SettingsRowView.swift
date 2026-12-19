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

    private let label: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    init(in contentView: UIView) {
        super.init(frame: .zero)
        spacing = Constants.spacing
        alignment = .center
        addArrangedSubview(iconView)
        addArrangedSubview(label)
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

    private func leaveTheFullWidthToVeryLargeText() {
        iconView.isHidden = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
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
