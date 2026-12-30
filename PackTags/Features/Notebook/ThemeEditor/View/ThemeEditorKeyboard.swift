import UIKit

@MainActor
final class ThemeEditorKeyboard {
    private enum Constants {
        static let tabSize = CGSize(width: 56, height: 30)
        static let tabCornerRadius: CGFloat = 12
        static let tabMargin: CGFloat = 28
        static let tabSpacing: CGFloat = 8
        static let tabColor = UIColor(red: 0.86, green: 0.875, blue: 0.91, alpha: 1)
        static let tabColorInDarkMode = UIColor(red: 0.094, green: 0.106, blue: 0.137, alpha: 1)
    }

    private enum Strings {
        static let hide = "Hide keyboard".localized()
        static let search = "Search".localized()
    }

    private let textView: UITextView
    private let screen: UIView
    private let viewModel: ThemeEditorViewModel
    private let onHeightChange: (CGFloat) -> Void
    private let onShow: () -> Void

    init(
        textView: UITextView,
        screen: UIView,
        viewModel: ThemeEditorViewModel,
        onHeightChange: @escaping (CGFloat) -> Void,
        onShow: @escaping () -> Void
    ) {
        self.textView = textView
        self.screen = screen
        self.viewModel = viewModel
        self.onHeightChange = onHeightChange
        self.onShow = onShow
    }

    var isTyping: Bool {
        textView.isFirstResponder || isFindNavigatorVisible
    }

    func addTabsAndFollow() {
        textView.inputAccessoryView = makeTabs()
        follow()
    }

    func hide() {
        textView.findInteraction?.dismissFindNavigator()
        screen.endEditing(true)
        UIAccessibility.post(notification: .layoutChanged, argument: textView)
    }

    private func search() {
        viewModel.isSearching = true
        textView.findInteraction?.presentFindNavigator(showingReplace: false)
    }

    private var isFindNavigatorVisible: Bool {
        textView.findInteraction?.isFindNavigatorVisible == true
    }

    // MARK: - Tabs

    private func makeTabs() -> UIView {
        let searchTab = makeTab("magnifyingglass", spokenName: Strings.search) { [weak self] in self?.search() }
        searchTab.isAccessibilityElementBlock = { !UIAccessibility.isVoiceOverRunning }
        let tabs = UIStackView(arrangedSubviews: [
            searchTab,
            makeTab("keyboard.chevron.compact.down", spokenName: Strings.hide) { [weak self] in self?.hide() }
        ])
        tabs.spacing = Constants.tabSpacing
        tabs.translatesAutoresizingMaskIntoConstraints = false

        let row = UIView(frame: CGRect(origin: .zero, size: Constants.tabSize))
        row.autoresizingMask = .flexibleWidth
        row.addSubview(tabs)
        NSLayoutConstraint.activate([
            tabs.trailingAnchor.constraint(equalTo: row.safeAreaLayoutGuide.trailingAnchor, constant: -Constants.tabMargin),
            tabs.bottomAnchor.constraint(equalTo: row.bottomAnchor)
        ])
        return row
    }

    private func makeTab(_ systemName: String, spokenName: String, action: @escaping () -> Void) -> UIView {
        let tab = UIButton(type: .system, primaryAction: UIAction { _ in
            Haptics.tap()
            action()
        })
        tab.setImage(UIImage(systemName: systemName), for: .normal)
        tab.tintColor = .brandAccentForeground
        tab.accessibilityLabel = spokenName
        tab.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark ? Constants.tabColorInDarkMode : Constants.tabColor
        }
        tab.layer.cornerRadius = Constants.tabCornerRadius
        tab.layer.cornerCurve = .continuous
        tab.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        NSLayoutConstraint.activate([
            tab.widthAnchor.constraint(equalToConstant: Constants.tabSize.width),
            tab.heightAnchor.constraint(equalToConstant: Constants.tabSize.height)
        ])
        return tab
    }

    // MARK: - Position

    private func follow() {
        NotificationCenter.default.addObserver(
            self, selector: #selector(keyboardWillChangeFrame),
            name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(keyboardDidShow),
            name: UIResponder.keyboardDidShowNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc private func keyboardWillChangeFrame(_ notification: Notification) {
        guard let keyboard = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let window = screen.window else { return }
        let keyboardTop = screen.convert(keyboard, from: window.screen.coordinateSpace).minY
        onHeightChange(max(0, screen.bounds.maxY - keyboardTop))
    }

    @objc private func keyboardDidShow() {
        viewModel.isSearching = isFindNavigatorVisible
        viewModel.isKeyboardOpen = isTyping
        DispatchQueue.main.async { [weak self] in self?.onShow() }
    }

    @objc private func keyboardWillHide() {
        viewModel.isSearching = false
        viewModel.isKeyboardOpen = false
        onHeightChange(0)
    }
}
