import UIKit
import NeumorphicUIKit

final class PackCell: UITableViewCell, ReusableCellProtocol {
    private enum Strings {
        static let copyLabel = "Copy".localized()
        static let openPackHint = "Opens the pack in the editor".localized()
    }
    
    private enum Constants {
        static let badgeFontSize = CGFloat(12)
        static let badgeTopSpacing = CGFloat(5)
        static let badgeBottomInset = CGFloat(8)
        
        static let copyButtonShadowRadius = CGFloat(7)
        static let copyButtonFontSize = CGFloat(17)
        static let copyButtonRightPadding = CGFloat(30)
        static let copyButtonHeight = CGFloat(44)
        static let copyButtonWidth = CGFloat(80)
        static let copyButtonCornerRadius = copyButtonHeight/2
        
        static let value10 = CGFloat(10)
        
        static let value55 = CGFloat(55)
        
        static let cellLabelFontSize = CGFloat(19)
    }
    
    private let containerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.clipsToBounds = true
        view.isAccessibilityElement = true
        view.accessibilityTraits = .button
        view.accessibilityHint = Strings.openPackHint
        return view
    }()
    
    private let cellLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .headline).scaledFont(
            for: UIFont.boldSystemFont(ofSize: Constants.cellLabelFontSize))
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let badgeLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: UIFont.boldSystemFont(ofSize: Constants.badgeFontSize))
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    var buttonTapCallback: () -> Void = { }
        
    private let copyButton: UIButton = {
        let fontSize = Constants.copyButtonFontSize
        let btn = UIButton(
            frame: CGRect(
                x: 0,
                y: 0,
                width: Constants.copyButtonWidth,
                height: Constants.copyButtonHeight))
        btn.setTitleColor(.customTextColor, for: .normal)
        btn.setTitle(Strings.copyLabel, for: .normal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.titleLabel?.font = UIFontMetrics(forTextStyle: .headline).scaledFont(
            for: .systemFont(ofSize: fontSize, weight: .semibold))
        btn.titleLabel?.adjustsFontForContentSizeCategory = true
        btn.titleLabel?.numberOfLines = 0
        btn.setContentHuggingPriority(.required, for: .horizontal)
        btn.setContentHuggingPriority(.required, for: .vertical)

        btn.neumorphism(
            cornerRadius: Constants.copyButtonCornerRadius,
            shadowRadius: Constants.copyButtonShadowRadius)

        return btn
    }()
    
    @objc private func startTap(sender: UIButton) {
        sender.pressDown()
    }

    @objc private func didTapButton(sender: UIButton) {
        sender.pressUp(settle: true)
        buttonTapCallback()
    }

    @objc private func dragOutButton(sender: UIButton) {
        sender.pressUp()
    }
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    private func setupUI() {
        self.contentView.backgroundColor = .colorBkgd
        self.backgroundColor = .clear

        containerView.addSubview(cellLabel)
        containerView.addSubview(badgeLabel)
        self.contentView.addSubview(containerView)
        self.contentView.addSubview(copyButton)

        copyButton.addTarget(self, action: #selector(didTapButton), for: .touchUpInside)
        copyButton.addTarget(self, action: #selector(startTap), for: .touchDown)
        copyButton.addTarget(self, action: #selector(dragOutButton(sender:)), for: .touchDragExit)

        containerView.centerYAnchor.constraint(equalTo: self.contentView.centerYAnchor).isActive = true
        containerView.leadingAnchor.constraint(
            equalTo: self.contentView.leadingAnchor,
            constant: Constants.copyButtonRightPadding).isActive = true
        
        containerView.trailingAnchor.constraint(
            equalTo: self.copyButton.leadingAnchor,
            constant: -Constants.value10).isActive = true
        containerView.heightAnchor.constraint(
            greaterThanOrEqualToConstant: Constants.value55).isActive = true
        
        cellLabel.topAnchor.constraint(equalTo: self.containerView.topAnchor).isActive = true
        cellLabel.leadingAnchor.constraint(equalTo: self.containerView.leadingAnchor).isActive = true
        cellLabel.trailingAnchor.constraint(equalTo: self.containerView.trailingAnchor).isActive = true
        
        NSLayoutConstraint.activate([
            badgeLabel.topAnchor.constraint(equalTo: cellLabel.bottomAnchor, constant: Constants.badgeTopSpacing),
            badgeLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            badgeLabel.bottomAnchor.constraint(
                equalTo: containerView.bottomAnchor, constant: -Constants.badgeBottomInset),
            badgeLabel.trailingAnchor.constraint(lessThanOrEqualTo: containerView.trailingAnchor)
        ])

        copyButton.widthAnchor.constraint(
            greaterThanOrEqualToConstant: Constants.copyButtonWidth).isActive = true
        copyButton.heightAnchor.constraint(
            greaterThanOrEqualToConstant: Constants.copyButtonHeight).isActive = true
        copyButton.trailingAnchor.constraint(
            equalTo: self.contentView.trailingAnchor,
            constant: -Constants.copyButtonRightPadding).isActive = true
        copyButton.centerYAnchor.constraint(
            equalTo: self.contentView.centerYAnchor).isActive = true
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        copyButton.resizeNeumorphicShadows(cornerRadius: copyButton.bounds.height / 2)
    }

    func roundTopCornersOfTheRow(radius: CGFloat) {
        contentView.roundTopCorners(radius: radius)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        self.copyButton.pressUp()
    }

    func configure(with row: PackListViewModel.PackRow?) {
        cellLabel.text = row?.firstTag
        badgeLabel.text = row?.badge
        containerView.accessibilityLabel = [row?.firstTag, row?.badge].compactMap { $0 }.joined(separator: ", ")
        copyButton.accessibilityLabel = [Strings.copyLabel, row?.firstTag].compactMap { $0 }.joined(separator: " ")
    }
}
