import UIKit
import SwiftUI
import TapTagKit
import NeumorphicSwiftUI

final class ThemeEditorViewController: UIViewController {
    private enum Constants {
        static let gapAroundTheText: CGFloat = 8
        static let roomForTheSelectionBar: CGFloat = 90
        static let partOfTheBarThatGrows: CGFloat = 43
        static let keyboardTabSize = CGSize(width: 56, height: 30)
        static let keyboardTabCornerRadius: CGFloat = 12
        static let keyboardTabMargin: CGFloat = 28
        static let keyboardTabSpacing: CGFloat = 8
        static let keyboardColor = UIColor(red: 0.86, green: 0.875, blue: 0.91, alpha: 1)
        static let keyboardColorInDarkMode = UIColor(red: 0.094, green: 0.106, blue: 0.137, alpha: 1)
        static let textFontSize: CGFloat = 17
        static let textCornerRadius: CGFloat = 12
        static let hashtagLanguage = "en"
        static let textInset = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        static let narrowTextInset = UIEdgeInsets(top: 0, left: 2, bottom: 0, right: 2)
        static let marginAboveAndBelowTheText: CGFloat = 14
        static let narrowMargin: CGFloat = 10
        static let coverImageSize = CGSize(width: 600, height: 600)
        static let thumbnailSize = CGSize(width: 135.333, height: 135.333)
        static let jpegQuality: CGFloat = 0.8
        static let keyboardAnimationDuration: TimeInterval = 0.25
        static let highlightAlpha: CGFloat = 0.16
        static let highlightAlphaInDarkMode: CGFloat = 0.4
    }

    private enum Strings {
        static let noTextRecognized = "No text found in the photo.".localized()
        static let hideKeyboard = "Hide keyboard".localized()
        static let search = "Search".localized()
        static let hashtags = "Hashtags".localized()
        static let imageSelected = "Image selected! Save to update.".localized()
    }

    // MARK: - Dependencies

    private let viewModel: ThemeEditorViewModel

    // MARK: - UI

    private let themeTextView: TapTextView = {
        let textView = TapTextView()
        var configuration = TapTextView.Configuration(
            tagHighlightColor: .brandAccentForeground,
            selectedTagTextColor: .systemBackground)
        configuration.accessibility.selectButtonLabel = "Select hashtags".localized()
        configuration.accessibility.language = Constants.hashtagLanguage
        configuration.highlightsCancelInConfirmation = true
        textView.configuration = configuration
        textView.font = .rounded(size: Constants.textFontSize, scalingLike: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.textColor = .titleText
        textView.backgroundColor = .clear
        textView.layer.cornerRadius = Constants.textCornerRadius
        textView.layer.cornerCurve = .continuous
        textView.clipsToBounds = true
        textView.tintColor = .brandAccentForeground
        textView.isFindInteractionEnabled = true
        textView.keyboardDismissMode = .interactive
        textView.autocorrectionType = .no
        textView.spellCheckingType = .no
        textView.keyboardType = .twitter
        textView.smartQuotesType = .no
        return textView
    }()

    private lazy var textArea = WholeLinesView(textView: themeTextView, background: makeWell())
    private let spinner = UIActivityIndicatorView()

    // MARK: - State

    private var newCoverImage: UIImage?
    private var hasPickedACover = false
    private var gapAboveTheKeyboard: NSLayoutConstraint?
    private var gapAboveTheBottom: NSLayoutConstraint?
    private var sideMargins: [NSLayoutConstraint] = []

    var packToHighlight: String?

    private let imagePicker = ThemeImagePicker()

    // MARK: - Init

    init(viewModel: ThemeEditorViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .colorBkgd
        navigationController?.setNavigationBarHidden(true, animated: false)

        addTheTextInItsWell(below: addHeader())
        themeTextView.tagDelegate = self
        themeTextView.delegate = self
        themeTextView.accessibilityLabel = Strings.hashtags
        themeTextView.configuration.accessibility.restingSummary = { [viewModel] _ in viewModel.hashtagCountText }
        setupSpinner()
        followTheKeyboard()

        loadEntries()

        if viewModel.isNewTheme { showNameThemeAlert() }
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        view.layoutIfNeeded()
        if let pack = packToHighlight { highlight(pack) }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let pack = packToHighlight { announceHighlight(of: pack) }
        packToHighlight = nil
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        view.endEditing(true)
    }

    // MARK: - Setup

    private func addHeader() -> UIView {
        let header = addHosted(ThemeEditorHeaderView(
            viewModel: viewModel,
            onCancel: { [weak self] in self?.cancel() },
            onSave: { [weak self] in self?.save() },
            tools: ThemeEditorTools(
                select: { [weak self] in self?.themeTextView.beginSelection() },
                shuffle: { [weak self] in self?.shuffle() },
                scanText: { [weak self] in self?.importTextFromPhoto() },
                changeCover: { [weak self] in self?.pickCoverImage() },
                rename: { [weak self] in self?.showNameThemeAlert() })),
            constraints: { header in [
                header.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor),
                header.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
                header.trailingAnchor.constraint(equalTo: self.view.trailingAnchor)
            ] })
        header.setContentHuggingPriority(.required, for: .vertical)
        header.setContentCompressionResistancePriority(.required, for: .vertical)
        return header
    }

    private func makeWell() -> UIView {
        let well = addHosted(
            Color.clear
                .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: ScreenLayout.cornerRadius))
                .neumorphicMetrics(.well)
                .accessibilityHidden(true),
            constraints: { _ in [] })
        well.isUserInteractionEnabled = false
        return well
    }

    private func addTheTextInItsWell(below header: UIView) {
        textArea.verticalMargin = Constants.marginAboveAndBelowTheText
        textArea.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(textArea)
        textArea.topAnchor.constraint(equalTo: header.bottomAnchor).isActive = true
        gapAboveTheBottom = textArea.bottomAnchor.constraint(
            lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Constants.gapAroundTheText)
        gapAboveTheBottom?.isActive = true
        keepRoomForTheSelectionBar()
        let gapAboveTheKeyboard = textArea.bottomAnchor.constraint(
            equalTo: view.bottomAnchor, constant: -Constants.gapAroundTheText)
        gapAboveTheKeyboard.priority = .defaultHigh
        gapAboveTheKeyboard.isActive = true
        self.gapAboveTheKeyboard = gapAboveTheKeyboard
        sideMargins = [
            textArea.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: textArea.trailingAnchor)
        ]
        NSLayoutConstraint.activate(sideMargins)
        fitTheMarginsToTheTextSize()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (editor: Self, _) in
            editor.fitTheMarginsToTheTextSize()
            editor.keepRoomForTheSelectionBar()
        }
        themeTextView.inputAccessoryView = makeKeyboardTabs()
    }

    private func keepRoomForTheSelectionBar() {
        let hasVeryLargeText = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        let growth = UIFontMetrics(forTextStyle: .body).scaledValue(
            for: Constants.partOfTheBarThatGrows, compatibleWith: traitCollection) - Constants.partOfTheBarThatGrows
        let room = hasVeryLargeText ? Constants.gapAroundTheText : Constants.roomForTheSelectionBar + max(0, growth)
        gapAboveTheBottom?.constant = -max(themeTextView.actionBarHeight, room)
    }

    private func fitTheMarginsToTheTextSize() {
        let hasVeryLargeText = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        themeTextView.textContainerInset = hasVeryLargeText ? Constants.narrowTextInset : Constants.textInset
        for margin in sideMargins {
            margin.constant = hasVeryLargeText ? Constants.narrowMargin : ScreenLayout.margin
        }
        textArea.keepsLinesWhole = !hasVeryLargeText
    }

    private func addHosted(_ content: some View, constraints: (UIView) -> [NSLayoutConstraint]) -> UIView {
        let host = UIHostingController(rootView: content.packTagsStyle())
        host.sizingOptions = .intrinsicContentSize
        host.safeAreaRegions = []
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)
        NSLayoutConstraint.activate(constraints(host.view))
        return host.view
    }

    private func setupSpinner() {
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func loadEntries() {
        if let text = viewModel.contentForDisplay() {
            show(text)
        }
        if viewModel.needsDefaultCover {
            newCoverImage = UIImage(named: "logoLong")
        }
    }

    private func show(_ text: String) {
        themeTextView.text = text
        updateTheCount()
    }

    private func updateTheCount() {
        viewModel.countHashtags(in: themeTextView.text ?? "")
    }

    private func replaceText(with text: String) {
        show(text)
        UIAccessibility.post(notification: .layoutChanged, argument: themeTextView)
    }

    // MARK: - Save

    private func save() {
        do {
            try viewModel.save(rawText: themeTextView.text, newCover: newCoverImage.map(cover(from:)))
        } catch {
            return AlertPresenter.showSaveError(from: self)
        }
        dismiss(animated: true) { [weak self] in
            self?.viewModel.didClose(afterSaving: true)
        }
    }

    private func cover(from image: UIImage) -> ThemeEditorViewModel.Cover {
        ThemeEditorViewModel.Cover(
            image: image.jpegData(compressionQuality: Constants.jpegQuality),
            thumbnail: image.resized(to: Constants.thumbnailSize).jpegData(compressionQuality: Constants.jpegQuality))
    }

    // MARK: - Cancel

    private func cancel() {
        guard viewModel.hasUnsavedChanges(rawText: themeTextView.text, coverChanged: hasPickedACover) else {
            return closeWithoutSaving()
        }
        AlertPresenter.showDiscardChanges(from: self) { [weak self] in self?.closeWithoutSaving() }
    }

    private func closeWithoutSaving() {
        dismiss(animated: true) { [weak self] in
            self?.viewModel.didClose(afterSaving: false)
        }
    }
}

// MARK: - Text changes and hashtag selection

extension ThemeEditorViewController: TapTextViewDelegate {
    private func shuffle() {
        replaceText(with: viewModel.shuffleContent(rawText: themeTextView.text ?? ""))
    }

    func tapTextViewDidStartSelection(_ textView: TapTextView) {
        viewModel.isSelectingHashtags = true
    }

    func tapTextViewDidFinishSelection(_ textView: TapTextView) {
        viewModel.isSelectingHashtags = false
    }

    func tapTextView(_ textView: TapTextView, didChangeActionBarHeight height: CGFloat) {
        keepRoomForTheSelectionBar()
    }

    func tapTextViewDidChangeText(_ textView: TapTextView) {
        updateTheCount()
    }
}

// MARK: - Editing and scrolling

extension ThemeEditorViewController: UITextViewDelegate {
    func textViewDidBeginEditing(_ textView: UITextView) {
        textArea.keepVoiceOverInTheText(true)
        textView.accessibilityLabel = nil
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        textArea.keepVoiceOverInTheText(false)
        textView.accessibilityLabel = Strings.hashtags
    }

    func scrollViewWillEndDragging(
        _ scrollView: UIScrollView, withVelocity velocity: CGPoint,
        targetContentOffset: UnsafeMutablePointer<CGPoint>
    ) {
        targetContentOffset.pointee.y = textArea.offset(nearest: targetContentOffset.pointee.y)
    }
}

// MARK: - Keyboard and search

extension ThemeEditorViewController {
    private var isFindNavigatorVisible: Bool {
        themeTextView.findInteraction?.isFindNavigatorVisible == true
    }

    private var isTyping: Bool {
        themeTextView.isFirstResponder || isFindNavigatorVisible
    }

    private func makeKeyboardTabs() -> UIView {
        let searchTab = makeKeyboardTab("magnifyingglass", spokenName: Strings.search) { [weak self] in self?.search() }
        searchTab.isAccessibilityElementBlock = { !UIAccessibility.isVoiceOverRunning }
        let tabs = UIStackView(arrangedSubviews: [
            searchTab,
            makeKeyboardTab("keyboard.chevron.compact.down", spokenName: Strings.hideKeyboard) { [weak self] in
                self?.hideTheKeyboard()
            }
        ])
        tabs.spacing = Constants.keyboardTabSpacing
        tabs.translatesAutoresizingMaskIntoConstraints = false

        let row = UIView(frame: CGRect(origin: .zero, size: Constants.keyboardTabSize))
        row.autoresizingMask = .flexibleWidth
        row.addSubview(tabs)
        NSLayoutConstraint.activate([
            tabs.trailingAnchor.constraint(
                equalTo: row.safeAreaLayoutGuide.trailingAnchor, constant: -Constants.keyboardTabMargin),
            tabs.bottomAnchor.constraint(equalTo: row.bottomAnchor)
        ])
        return row
    }

    private func makeKeyboardTab(
        _ systemName: String,
        spokenName: String,
        action: @escaping () -> Void
    ) -> UIView {
        let tab = UIButton(type: .system, primaryAction: UIAction { _ in
            Haptics.tap()
            action()
        })
        tab.setImage(UIImage(systemName: systemName), for: .normal)
        tab.tintColor = .brandAccentForeground
        tab.accessibilityLabel = spokenName
        tab.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark ? Constants.keyboardColorInDarkMode : Constants.keyboardColor
        }
        tab.layer.cornerRadius = Constants.keyboardTabCornerRadius
        tab.layer.cornerCurve = .continuous
        tab.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        NSLayoutConstraint.activate([
            tab.widthAnchor.constraint(equalToConstant: Constants.keyboardTabSize.width),
            tab.heightAnchor.constraint(equalToConstant: Constants.keyboardTabSize.height)
        ])
        return tab
    }

    private func followTheKeyboard() {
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

    private func search() {
        viewModel.isSearching = true
        themeTextView.findInteraction?.presentFindNavigator(showingReplace: false)
    }

    @objc private func keyboardWillChangeFrame(_ notification: Notification) {
        guard let keyboard = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let window = view.window else { return }
        let keyboardTop = view.convert(keyboard, from: window.screen.coordinateSpace).minY
        endTheText(above: max(0, view.bounds.maxY - keyboardTop))
    }

    private func endTheText(above keyboardHeight: CGFloat) {
        gapAboveTheKeyboard?.constant = -keyboardHeight - Constants.gapAroundTheText
        UIView.animate(withDuration: Constants.keyboardAnimationDuration) { self.view.layoutIfNeeded() }
    }

    @objc private func keyboardDidShow() {
        viewModel.isSearching = isFindNavigatorVisible
        viewModel.isKeyboardOpen = isTyping
        DispatchQueue.main.async { [weak self] in self?.keepTheCursorVisible() }
    }

    private func hideTheKeyboard() {
        themeTextView.findInteraction?.dismissFindNavigator()
        view.endEditing(true)
        UIAccessibility.post(notification: .layoutChanged, argument: themeTextView)
    }

    override func accessibilityPerformEscape() -> Bool {
        if isTyping {
            hideTheKeyboard()
        } else if themeTextView.isSelecting {
            themeTextView.endSelection()
        } else {
            cancel()
        }
        return true
    }

    private func keepTheCursorVisible() {
        guard themeTextView.isFirstResponder else { return }
        view.layoutIfNeeded()
        themeTextView.scrollRangeToVisible(themeTextView.selectedRange)
        textArea.alignTheText()
    }

    @objc private func keyboardWillHide() {
        viewModel.isSearching = false
        viewModel.isKeyboardOpen = false
        endTheText(above: 0)
    }
}

// MARK: - Cover image & text recognition

extension ThemeEditorViewController {

    private func pickCoverImage() {
        imagePicker.present(from: self) { [weak self] image in
            guard let self else { return }
            self.newCoverImage = image.resized(to: Constants.coverImageSize)
            self.hasPickedACover = true
            AlertPresenter.showMessage(from: self, title: Strings.imageSelected)
        }
    }

    private func importTextFromPhoto() {
        imagePicker.present(from: self) { [weak self] image in
            guard let self else { return }
            self.spinner.startAnimating()
            Task {
                let text = await TextRecognizer.recognizeText(image: image)
                self.spinner.stopAnimating()
                guard !text.isEmpty else {
                    AlertPresenter.showMessage(from: self, title: Strings.noTextRecognized)
                    return
                }
                self.replaceText(with: self.viewModel.contentByPrepending(
                    recognizedText: text,
                    to: self.themeTextView.text ?? ""))
            }
        }
    }
}

// MARK: - Theme name alert

extension ThemeEditorViewController {

    private func showNameThemeAlert() {
        let alert = viewModel.nameAlert
        AlertPresenter.showTextInputAlert(
            from: self,
            title: alert.title,
            placeholder: alert.placeholder
        ) { [weak self] inputName in
            self?.viewModel.themeTitle = inputName
        }
    }
}

// MARK: - Pack highlight (opened by tapping a pack)

extension ThemeEditorViewController {

    private func announceHighlight(of pack: String) {
        guard let announcement = viewModel.spokenHighlight(of: pack) else { return }
        UIAccessibility.post(
            notification: .announcement,
            argument: NSAttributedString(
                string: announcement, attributes: [.accessibilitySpeechQueueAnnouncement: true]))
    }

    private func highlight(_ pack: String) {
        show((themeTextView.text ?? "") + "\n")
        guard let match = themeTextView.text.range(of: pack + "\n") else { return }

        let highlight = NSRange(match, in: themeTextView.text)
        let highlighted = NSMutableAttributedString(attributedString: themeTextView.attributedText)
        highlighted.addAttribute(
            .backgroundColor,
            value: highlightColor,
            range: highlight)
        themeTextView.attributedText = highlighted
        scrollToStart(of: highlight)
    }

    private var highlightColor: UIColor {
        UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            return .brandAccent.withAlphaComponent(
                isDark ? Constants.highlightAlphaInDarkMode : Constants.highlightAlpha)
        }
    }

    private func scrollToStart(of highlight: NSRange) {
        themeTextView.scrollRangeToVisible(highlight)
        themeTextView.scrollRangeToVisible(NSRange(location: highlight.location, length: 1))
        textArea.alignTheText()
    }
}
