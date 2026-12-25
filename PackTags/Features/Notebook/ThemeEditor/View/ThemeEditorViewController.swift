import UIKit
import TapTagKit

final class ThemeEditorViewController: UIViewController {
    private enum Constants {
        static let contentInset: CGFloat = 8
        static let coverImageSize = CGSize(width: 600, height: 600)
        static let thumbnailSize = CGSize(width: 135.333, height: 135.333)
        static let jpegQuality: CGFloat = 0.8
        static let highlightAlpha: CGFloat = 0.3
    }

    private enum Strings {
        static let rename = "Rename".localized()
        static let editPicture = "Edit picture".localized()
        static let textRecognition = "Text Recognition".localized()
        static let shuffleHashtags = "Shuffle hashtags".localized()
        static let menuSectionEdit = "Edit...".localized()
        static let menuSectionImport = "Import...".localized()
        static let menuSectionManage = "Manage...".localized()
        static let themeOptions = "Theme options".localized()
        static let noTextRecognized = "No text found in the photo.".localized()
        static let imageSelected = "Image selected! Save to update.".localized()
    }

    // MARK: - Dependencies

    private let viewModel: ThemeEditorViewModel

    // MARK: - UI

    private let themeTextView: TapTextView = {
        let textView = TapTextView()
        var configuration = TapTextView.Configuration(
            tagHighlightColor: .selectionAccent,
            selectedTagTextColor: .systemBackground)
        configuration.accessibility.selectButtonLabel = "Select hashtags".localized()
        textView.configuration = configuration
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.textColor = .label
        textView.backgroundColor = .systemBackground
        textView.keyboardDismissMode = .interactive
        textView.autocorrectionType = .no
        textView.spellCheckingType = .no
        textView.keyboardType = .twitter
        textView.smartQuotesType = .no
        textView.translatesAutoresizingMaskIntoConstraints = false
        return textView
    }()

    private lazy var saveButton: UIBarButtonItem = UIBarButtonItem(
        barButtonSystemItem: .save,
        target: self,
        action: #selector(save))

    private lazy var cancelButton: UIBarButtonItem = UIBarButtonItem(
        barButtonSystemItem: .cancel,
        target: self,
        action: #selector(cancel))

    private let findButton = KeyboardFindButton()

    private let spinner = UIActivityIndicatorView()

    // MARK: - State

    private var newCoverImage: UIImage?
    private var hasPickedACover = false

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
        view.backgroundColor = .systemBackground

        setupViewHierarchy()
        setupConstraints()
        setupNavigationItems()
        setupSpinner()
        findButton.attach(to: themeTextView, in: view)

        loadEntries()
        themeTitleDidChange()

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

    private func setupViewHierarchy() {
        view.addSubview(themeTextView)
    }

    private func setupConstraints() {
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            themeTextView.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: Constants.contentInset),
            themeTextView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: Constants.contentInset),
            themeTextView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -Constants.contentInset),
            themeTextView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -Constants.contentInset)
        ])
    }

    private func setupNavigationItems() {
        navigationItem.leftBarButtonItem = cancelButton
        navigationItem.rightBarButtonItems = [saveButton, buttonMenu(), themeTextView.makeTapTextViewButton()]
        navigationController?.view.tintColor = UITextView.appearance().tintColor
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
            themeTextView.text = text
        }
        if viewModel.needsDefaultCover {
            newCoverImage = UIImage(named: "logoLong")
        }
    }

    private func themeTitleDidChange() {
        saveButton.isEnabled = viewModel.canSave
        themeTextView.accessibilityLabel = viewModel.spokenEditorName
    }

    private func replaceText(with text: String) {
        themeTextView.text = text
        UIAccessibility.post(notification: .layoutChanged, argument: themeTextView)
    }

    // MARK: - Save

    @objc private func save() {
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

    @objc private func cancel() {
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

// MARK: - Options menu

extension ThemeEditorViewController {

    private func buttonMenu() -> UIBarButtonItem {
        let editName = UIAction(
            title: Strings.rename,
            image: UIImage(systemName: "tag")
        ) { [weak self] _ in
            self?.showNameThemeAlert()
        }

        let editPicture = UIAction(
            title: Strings.editPicture,
            image: UIImage(systemName: "photo.on.rectangle.angled")
        ) { [weak self] _ in
            self?.pickCoverImage()
        }

        let textRecon = UIAction(
            title: Strings.textRecognition,
            image: UIImage(systemName: "doc.text.viewfinder")
        ) { [weak self] _ in
            self?.importTextFromPhoto()
        }

        let shuffle = UIAction(
            title: Strings.shuffleHashtags,
            image: UIImage(systemName: "shuffle.circle")
        ) { [weak self] _ in
            guard let self, let textToShuffle = self.themeTextView.text else { return }
            self.replaceText(with: self.viewModel.shuffleContent(rawText: textToShuffle))
        }

        let edit = UIMenu(
            title: Strings.menuSectionEdit,
            options: .displayInline,
            children: [editName, editPicture])

        let htgImport = UIMenu(
            title: Strings.menuSectionImport,
            options: .displayInline,
            children: [textRecon])

        let manage = UIMenu(
            title: Strings.menuSectionManage,
            options: .displayInline,
            children: [shuffle])

        let item = UIBarButtonItem(
            image: UIImage(systemName: "ellipsis.circle"),
            primaryAction: nil,
            menu: UIMenu(title: "", children: [edit, htgImport, manage]))
        item.accessibilityLabel = Strings.themeOptions
        return item
    }
}

// MARK: - Cover image & text recognition

extension ThemeEditorViewController {

    private func pickCoverImage() {
        imagePicker.present(from: self) { [weak self] image in
            guard let self else { return }
            self.newCoverImage = image.resized(to: Constants.coverImageSize)
            self.hasPickedACover = true
            AlertPresenter.showMessage(from: self, title: "", message: Strings.imageSelected)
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
                    AlertPresenter.showMessage(from: self, title: "", message: Strings.noTextRecognized)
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
            message: alert.message,
            placeholder: alert.placeholder
        ) { [weak self] inputName in
            self?.viewModel.themeTitle = inputName
            self?.themeTitleDidChange()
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
        themeTextView.text = (themeTextView.text ?? "") + "\n"
        guard let match = themeTextView.text.range(of: pack + "\n") else { return }

        let highlight = NSRange(match, in: themeTextView.text)
        let highlighted = NSMutableAttributedString(attributedString: themeTextView.attributedText)
        highlighted.addAttribute(
            .backgroundColor,
            value: UIColor.customPurple.withAlphaComponent(Constants.highlightAlpha),
            range: highlight)
        themeTextView.attributedText = highlighted
        scrollToStart(of: highlight)
    }

    private func scrollToStart(of highlight: NSRange) {
        themeTextView.scrollRangeToVisible(highlight)
        themeTextView.scrollRangeToVisible(NSRange(location: highlight.location, length: 1))
    }
}
