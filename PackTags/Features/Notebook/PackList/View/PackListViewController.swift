import UIKit
import TableViewControllerCoverKit

final class PackListViewController: CoverImageTableViewController {
    private enum Strings {
        static let instagram = "Instagram".localized()
        static let username = "Username".localized()
        static let enterUsername = "Enter Username".localized()
        static let redirectionAlertMessage = "PackTags will redirect you to this account each, time the copy button is tapped.".localized()
        // swiftlint:disable:next line_length
        static let stopRedirectionAlertMessage = "PackTags will stop redirecting you to this account, each time the copy button is tapped.".localized()
        static let undoRedirection = "Tap the button again to undo.".localized()
        static let deletePack = "Delete pack".localized()
        static let editTheme = "Edit theme".localized()
        static let instagramRedirect = "Instagram redirect".localized()
        static let ok = "Ok".localized()
        static let edit = "Edit".localized()
        static let back = "Back".localized()
    }

    private enum Constants {
        static let afterCopy: TimeInterval = 0.8
        static let afterReorder: TimeInterval = 0.5
        static let defaultRowHeight: CGFloat = 108
        static let firstRowCornerRadius: CGFloat = 22
        static let titleFontSize: CGFloat = 21
    }

    private let viewModel: PackListViewModel

    private weak var systemSwipeBackDelegate: UIGestureRecognizerDelegate?
    private var instagramRedirectTask: Task<Void, Never>?
    private var hasCoverImage = false
    private var arePhotoButtonsShown = false
    private var shownRowHeights: [Int: CGFloat] = [:]

    private var packs: [String] { viewModel.packs }

    private var coverImage: UIImage? {
        viewModel.coverImageData.flatMap(UIImage.init(data:))
    }

    init(style: UITableView.Style, viewModel: PackListViewModel) {
        self.viewModel = viewModel
        super.init(style: style)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        instagramRedirectTask?.cancel()
    }

    // MARK: - Lifecycle

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        keepTheSwipeBack()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        instagramRedirectTask?.cancel()
        giveTheSwipeBackToTheSystem()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = viewModel.title


        tableView.register(PackCell.self)
        tableView.backgroundColor = .colorBkgd
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension

        viewModel.loadPacks()
        barBackgroundColor = .colorBkgd
        barTitleFont = .roundedWithFixedSize(Constants.titleFontSize, weight: .bold)
        showCoverImage()
        arePhotoButtonsShown = hasCoverImage
        showBarButtons(animated: false)
    }

    private func showCoverImage() {
        let coverImage = coverImage
        hasCoverImage = coverImage != nil
        guard let coverImage else { return }
        setCoverImage(coverImage)
    }

}

// MARK: - Bar buttons
extension PackListViewController: UIGestureRecognizerDelegate {
    private var barActions: [RoundBarButton] {
        [
            RoundBarButton(systemName: "camera", accessibilityLabel: Strings.instagramRedirect) { [weak self] in
                self?.statusAutoDirectToInstagram()
            },
            RoundBarButton(systemName: "square.and.pencil", accessibilityLabel: Strings.editTheme) { [weak self] in
                self?.presentThemeVC(showingPack: nil)
            }
        ]
    }

    private func showBarButtons(animated: Bool) {
        if arePhotoButtonsShown {
            navigationItem.setLeftBarButton(nil, animated: animated)
            navigationItem.setRightBarButtonItems(UIBarButtonItem.glass(barActions), animated: animated)
        } else {
            navigationItem.setLeftBarButton(.round([roundBackButton]), animated: animated)
            navigationItem.setRightBarButtonItems([.round(barActions)], animated: animated)
        }
    }

    private var roundBackButton: RoundBarButton {
        RoundBarButton(systemName: "chevron.backward", accessibilityLabel: Strings.back) { [weak self] in
            self?.goBack()
        }
    }

    private func matchTheBarButtonsToWhatIsBehindThem() {
        let isPhotoBehind = hasCoverImage && isPhotoBehindTheBar
        guard isPhotoBehind != arePhotoButtonsShown else { return }
        arePhotoButtonsShown = isPhotoBehind
        showBarButtons(animated: true)
    }

    private var isPhotoBehindTheBar: Bool {
        let topOfTheRows = -tableView.contentOffset.y
        return topOfTheRows > view.safeAreaInsets.top
    }

    override func scrollViewDidScroll(_ scrollView: UIScrollView) {
        super.scrollViewDidScroll(scrollView)
        guard viewIfLoaded?.window != nil else { return }
        matchTheBarButtonsToWhatIsBehindThem()
    }

    private func goBack() {
        navigationController?.popViewController(animated: true)
    }

    override func accessibilityPerformEscape() -> Bool {
        goBack()
        return true
    }

    private func keepTheSwipeBack() {
        let swipeBack = navigationController?.interactivePopGestureRecognizer
        guard swipeBack?.delegate !== self else { return }
        systemSwipeBackDelegate = swipeBack?.delegate
        swipeBack?.delegate = self
    }

    private func giveTheSwipeBackToTheSystem() {
        guard let systemSwipeBackDelegate else { return }
        navigationController?.interactivePopGestureRecognizer?.delegate = systemSwipeBackDelegate
    }
}

// MARK: - Editor round trip (called by the coordinator)
extension PackListViewController {
    private func editorDidSave() {
        viewModel.loadPacks()
        tableView.reloadData()
        navigationItem.title = viewModel.title
        showCoverImage()
        matchTheBarButtonsToWhatIsBehindThem()
    }
}

// MARK: - Data source & delegate
extension PackListViewController {
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        return configureCell(indexPath: indexPath)
    }
    
    override func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        return addSCellSwipeAccessory(indexPath: indexPath)
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return packs.count
    }
    
    override func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        shownRowHeights[indexPath.row] ?? Constants.defaultRowHeight
    }

    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        shownRowHeights[indexPath.row] = cell.frame.height
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        openPack(at: indexPath.row)
    }
}

// MARK: - Cell configuration & swipe
extension PackListViewController {
    private func configureCell(indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeue(PackCell.self, for: indexPath)

        guard let row = viewModel.packRow(at: indexPath.row) else { return cell }

        cell.show(
            PackRowView(
                row: row,
                topCornerRadius: indexPath.row == 0 ? Constants.firstRowCornerRadius : 0,
                onOpen: { [weak self] in self?.openPack(at: indexPath.row) },
                onCopy: { [weak self] in self?.copyPack(at: indexPath.row) }))
        return cell
    }

    private func openPack(at index: Int) {
        guard packs.indices.contains(index) else { return }
        presentThemeVC(showingPack: packs[index])
    }

    private func copyPack(at index: Int) {
        viewModel.copyPack(at: index)
        Haptics.tapLightly()
        goInsta()
    }

    private func addSCellSwipeAccessory(indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard packs.indices.contains(indexPath.row) else { return nil }
        let swipedPack = packs[indexPath.row]
        let delete = UIContextualAction(style: .destructive, title: Strings.deletePack) { [weak self] _, _, completion in
            completion(self?.deletePack(swipedPack) ?? false)
        }
        delete.backgroundColor = .deleteRed
        let swipeActions = UISwipeActionsConfiguration(actions: [delete])
        swipeActions.performsFirstActionWithFullSwipe = false
        return swipeActions
    }

    private func deletePack(_ pack: String) -> Bool {
        guard let row = packs.firstIndex(of: pack) else { return false }
        do {
            try viewModel.deletePack(at: row)
        } catch {
            AlertPresenter.showSaveError(from: self)
            return false
        }
        Haptics.succeed()
        tableView.performBatchUpdates {
            tableView.deleteRows(at: [IndexPath(row: row, section: 0)], with: .automatic)
        } completion: { [weak self] _ in
            self?.tableView.reloadData()
        }
        return true
    }
}

// MARK: - Compose & show
extension PackListViewController {
    private func presentThemeVC(showingPack pack: String?) {
        viewModel.editTheme(highlighting: pack) { [weak self] saved in
            if saved { self?.editorDidSave() }
        }
    }
}

// MARK: - Instagram redirect
extension PackListViewController {
    private func goInsta() {
        instagramRedirectTask?.cancel()
        instagramRedirectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Constants.afterCopy))
            guard !Task.isCancelled, let self else { return }
            let action = self.viewModel.postCopyAction()

            if let appURL = action.instagramAppURL, let webURL = action.instagramWebURL {
                ExternalLinkOpener.openAppURL(appURL: appURL, webURL: webURL)
            }
            if action.shouldMovePackToBottom {
                try? await Task.sleep(for: .seconds(Constants.afterReorder))
                guard !Task.isCancelled else { return }
                self.moveCopiedPackToBottom()
            }
        }
    }

    private func moveCopiedPackToBottom() {
        do {
            try viewModel.moveCopiedPackToBottom()
            tableView.reloadData()
        } catch {
            AlertPresenter.showSaveError(from: self)
        }
    }

    private func statusAutoDirectToInstagram() {
        switch viewModel.toggleInstagramRedirect() {
        case .promptForUsername:
            promptForInstagramUsername()
        case .enabled(let username):
            showRedirectMessageWithEdit(title: username, message: Strings.redirectionAlertMessage)
        case .disabled(let username):
            AlertPresenter.showMessage(from: self, title: username, message: Strings.stopRedirectionAlertMessage)
        }
    }

    private func promptForInstagramUsername() {
        AlertPresenter.showTextInputAlert(
            from: self,
            title: Strings.instagram,
            message: Strings.username,
            placeholder: Strings.enterUsername,
            text: viewModel.instagramUsername,
            contentType: .username
        ) { [weak self] inputName in
            guard let self else { return }
            let name = self.viewModel.saveInstagramUsername(inputName)
            self.showRedirectMessageWithEdit(
                title: name,
                message: Strings.redirectionAlertMessage + "\n\n" + Strings.undoRedirection)
        }
    }

    private func showRedirectMessageWithEdit(title: String, message: String) {
        let ok = UIAlertAction(title: Strings.ok, style: .default)
        let edit = UIAlertAction(title: Strings.edit, style: .default) { [weak self] _ in
            self?.promptForInstagramUsername()
        }
        AlertPresenter.show(from: self, title: title, message: message, actions: [edit, ok], preferred: ok)
    }

}
