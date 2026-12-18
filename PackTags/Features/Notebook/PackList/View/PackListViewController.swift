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
        static let delete = "Delete".localized()
        static let editTheme = "Edit theme".localized()
        static let instagramRedirect = "Instagram redirect".localized()
        static let ok = "Ok".localized()
        static let edit = "Edit".localized()
    }

    private enum Constants {
        static let afterCopy: TimeInterval = 0.8
        static let afterReorder: TimeInterval = 0.5
        static let rowsPerScreen: CGFloat = 6
        static let firstRowCornerRadius: CGFloat = 22
    }

    private let viewModel: PackListViewModel


    private let composeButton = UIBarButtonItem()
    private let instaButton = UIBarButtonItem()
    private var instagramRedirectTask: Task<Void, Never>?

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

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        instagramRedirectTask?.cancel()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = viewModel.title

        composeButton.image = UIImage(named: "EditPic")
        composeButton.target = self
        composeButton.action = #selector(didTapCompose)
        composeButton.accessibilityLabel = Strings.editTheme

        instaButton.image = UIImage(named: "insta2")
        instaButton.target = self
        instaButton.action = #selector(didTapInstagram)
        instaButton.accessibilityLabel = Strings.instagramRedirect

        navigationItem.rightBarButtonItems = [composeButton, instaButton]

        tableView.register(PackCell.self)
        tableView.backgroundColor = .colorBkgd

        viewModel.loadPacks()
        barBackgroundColor = .colorBkgd
        showCoverImage()
    }

    private func showCoverImage() {
        guard let coverImage else { return }
        setCoverImage(coverImage)
    }

    @objc private func didTapInstagram() {
        statusAutoDirectToInstagram()
    }
}

// MARK: - Editor round trip (called by the coordinator)
extension PackListViewController {
    private func editorDidSave() {
        viewModel.loadPacks()
        tableView.reloadData()
        navigationItem.title = viewModel.title
        showCoverImage()
        suspendsCoverStatusBarStyle = false
    }

    private func editorDidClose() {
        suspendsCoverStatusBarStyle = false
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
    
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        tableView.frame.size.height / Constants.rowsPerScreen
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard packs.indices.contains(indexPath.row) else { return }
        presentThemeVC(showingPack: packs[indexPath.row])
    }
}

// MARK: - Cell configuration & swipe
extension PackListViewController {
    private func configureCell(indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeue(PackCell.self, for: indexPath)

        let row = viewModel.packRow(at: indexPath.row)

        cell.cellLabel.text = row?.firstTag
        cell.subButton.setTitle(row?.badge, for: .normal)
        cell.configureAccessibility(firstTag: row?.firstTag)

        cell.buttonTapCallback = { [weak self] in
            self?.viewModel.copyPack(at: indexPath.row)
            self?.goInsta()
        }

        let detail = viewModel.packDetail(at: indexPath.row)
        cell.subButtonTapCallback = { [weak self] in
            guard let self else { return }
            AlertPresenter.showMessage(from: self, title: "", message: detail)
        }

        cell.roundTopCornersOfTheRow(radius: indexPath.row == 0 ? Constants.firstRowCornerRadius : 0)

        return cell
    }

    private func addSCellSwipeAccessory(indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard packs.indices.contains(indexPath.row) else { return nil }
        let swipedPack = packs[indexPath.row]
        let delete = UIContextualAction(style: .destructive, title: Strings.delete) { [weak self] _, _, completion in
            self?.deletePack(swipedPack)
            completion(true)
        }
        let swipeActions = UISwipeActionsConfiguration(actions: [delete])
        swipeActions.performsFirstActionWithFullSwipe = false
        return swipeActions
    }

    private func deletePack(_ pack: String) {
        guard let row = packs.firstIndex(of: pack) else { return }
        viewModel.deletePack(at: row)
        tableView.performBatchUpdates {
            tableView.deleteRows(at: [IndexPath(row: row, section: 0)], with: .automatic)
        } completion: { [weak self] _ in
            self?.tableView.reloadData()
        }
    }
}

// MARK: - Compose & show
extension PackListViewController {
    @objc private func didTapCompose() {
        presentThemeVC(showingPack: nil)
    }

    private func presentThemeVC(showingPack pack: String?) {
        suspendsCoverStatusBarStyle = true
        viewModel.editTheme(highlighting: pack) { [weak self] saved in
            if saved {
                self?.editorDidSave()
            } else {
                self?.editorDidClose()
            }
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
                self.viewModel.moveCopiedPackToBottom()
                self.tableView.reloadData()
            }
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
            text: viewModel.instagramUsername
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
