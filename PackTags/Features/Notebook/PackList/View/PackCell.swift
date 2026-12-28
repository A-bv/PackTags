import UIKit
import NeumorphicUIKit

final class PackCell: UITableViewCell, ReusableCellProtocol {
    private enum Strings {
        static let copyLabel = "Copy".localized()
        static let opensInTheEditor = "Opens the pack in the editor".localized()
    }
    
    private enum Constants {
        static let minimumRowHeight = CGFloat(96)
        static let horizontalPadding = CGFloat(30)
        static let verticalPadding = CGFloat(10)
        static let copyButtonSpacing = CGFloat(10)
        static let countFontSize = CGFloat(13)
        static let countTopSpacing = CGFloat(5)
        
        static let copyButtonShadowRadius = CGFloat(7)
        static let copyButtonFontSize = CGFloat(17)
        static let copyButtonHeight = CGFloat(44)
        static let copyButtonWidth = CGFloat(80)
        static let copyButtonCornerRadius = copyButtonHeight/2
        
        static let cellLabelFontSize = CGFloat(19)
        static let smallestTagScale = CGFloat(0.7)
    }
    
    private let rowStack: UIStackView = {
        let stack = UIStackView()
        stack.spacing = Constants.copyButtonSpacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private let packStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = Constants.countTopSpacing
        stack.isAccessibilityElement = true
        stack.accessibilityTraits = .button
        stack.accessibilityHint = Strings.opensInTheEditor
        return stack
    }()

    private let cellLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .headline).scaledFont(
            for: UIFont.boldSystemFont(ofSize: Constants.cellLabelFontSize))
        label.adjustsFontForContentSizeCategory = true
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = Constants.smallestTagScale
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let countLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: .systemFont(ofSize: Constants.countFontSize, weight: .medium))
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryText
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
        btn.setContentCompressionResistancePriority(.required, for: .horizontal)
        btn.setContentHuggingPriority(.required, for: .horizontal)
        btn.setContentHuggingPriority(.required, for: .vertical)

        btn.neumorphism(
            cornerRadius: Constants.copyButtonCornerRadius,
            shadowRadius: Constants.copyButtonShadowRadius)

        return btn
    }()
    
    private lazy var copyButtonWidth = copyButton.widthAnchor.constraint(
        equalToConstant: Constants.copyButtonWidth)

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

        packStack.addArrangedSubview(cellLabel)
        packStack.addArrangedSubview(countLabel)
        rowStack.addArrangedSubview(packStack)
        rowStack.addArrangedSubview(copyButton)
        contentView.addSubview(rowStack)

        copyButton.addTarget(self, action: #selector(didTapButton), for: .touchUpInside)
        copyButton.addTarget(self, action: #selector(startTap), for: .touchDown)
        copyButton.addTarget(self, action: #selector(dragOutButton(sender:)), for: .touchDragExit)

        NSLayoutConstraint.activate([
            contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: Constants.minimumRowHeight),
            rowStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            rowStack.topAnchor.constraint(
                greaterThanOrEqualTo: contentView.topAnchor, constant: Constants.verticalPadding),
            rowStack.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor, constant: Constants.horizontalPadding),
            rowStack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor, constant: -Constants.horizontalPadding),
            copyButton.heightAnchor.constraint(greaterThanOrEqualToConstant: Constants.copyButtonHeight),
            copyButtonWidth
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        contentView.layoutIfNeeded()
        copyButton.resizeNeumorphicShadows(cornerRadius: copyButton.bounds.height / 2)
    }

    func roundTopCornersOfTheRow(radius: CGFloat) {
        contentView.roundTopCorners(radius: radius)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        self.copyButton.pressUp()
    }

    private var isTextVeryLarge: Bool {
        traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    }

    func configure(with row: PackListViewModel.PackRow?) {
        rowStack.axis = isTextVeryLarge ? .vertical : .horizontal
        rowStack.alignment = isTextVeryLarge ? .leading : .center
        copyButtonWidth.constant = UIFontMetrics(forTextStyle: .headline)
            .scaledValue(for: Constants.copyButtonWidth, compatibleWith: traitCollection)
        cellLabel.numberOfLines = isTextVeryLarge ? 0 : 1
        cellLabel.text = row?.firstTag
        countLabel.text = row?.count
        let spokenFirstTag = row?.firstTag.map(VoiceOver.readingHashtags(in:))
        packStack.accessibilityLabel = [spokenFirstTag, row?.count].compactMap { $0 }.joined(separator: ", ")
        copyButton.accessibilityLabel = [Strings.copyLabel, spokenFirstTag].compactMap { $0 }.joined(separator: " ")
    }
}
