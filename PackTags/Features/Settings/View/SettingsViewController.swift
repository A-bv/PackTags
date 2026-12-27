import UIKit
import SafariServices
import MessageUI

final class SettingsViewController: UIViewController {
    private enum Strings {
        static let settingsTitle = "Settings".localized()
        static let instagram = "Instagram".localized()
        static let mailRecipient = "packtagsapp@gmail.com"
        static let contactUs = "Contact Us".localized()
        static let ok = "Ok".localized()
    }

    private let viewModel: SettingsViewModel

    private let tableView = UITableView(frame: .zero, style: .grouped)

    init(viewModel: SettingsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.navigationBar.putShadow(false)
        tableView.backgroundColor = .colorBkgd
        title = Strings.settingsTitle
        tableView.register(SettingsCell.self)
        tableView.register(SettingsSwitchCell.self)
        tableView.register(SettingsStepperCell.self)
        tableView.dataSource = self
        tableView.delegate = self
        viewModel.onViewEvent = { [weak self] event in self?.handle(event) }
        view.addSubview(tableView)
        tableView.frame = view.bounds
        hideTheNotebookSettingsFromVoiceOver()
    }

    private func hideTheNotebookSettingsFromVoiceOver() {
        updateWhetherTheNotebookSettingsAreShown()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateWhetherTheNotebookSettingsAreShown),
            name: UIAccessibility.voiceOverStatusDidChangeNotification,
            object: nil)
    }

    @objc private func updateWhetherTheNotebookSettingsAreShown() {
        viewModel.hidesNotebookSettings = UIAccessibility.isVoiceOverRunning
        tableView.reloadData()
    }

    private func handle(_ event: SettingsViewModel.ViewEvent) {
        switch event {
        case let .editInstagram(message, placeholder):
            presentInstagramAlert(message: message, placeholder: placeholder)
        case let .shareApp(url):
            presentShareSheet(for: url)
        case let .rateApp(writeReviewURL):
            UIApplication.shared.open(writeReviewURL)
        case let .openWebPage(url):
            presentWebPage(url)
        case .contactSupport:
            sendSupportEmail()
        case let .openExternalApp(appURL, webURL):
            ExternalLinkOpener.openAppURL(appURL: appURL, webURL: webURL)
        }
    }

    private func presentWebPage(_ url: URL) {
        let safari = SFSafariViewController(url: url)
        safari.modalPresentationStyle = .overFullScreen
        safari.modalTransitionStyle = .crossDissolve
        present(safari, animated: true)
    }
}

// MARK: - Presentation

private extension SettingsViewController {
    func presentInstagramAlert(message: String, placeholder: String) {
        AlertPresenter.showTextInputAlert(
            from: self,
            title: Strings.instagram,
            message: message,
            placeholder: placeholder,
            contentType: .username
        ) { [weak self] inputName in
            self?.viewModel.saveInstagramUsername(inputName)
        }
    }

    func presentShareSheet(for url: URL) {
        let activityViewController = UIActivityViewController(
            activityItems: [url],
            applicationActivities: nil)

        present(activityViewController, animated: true)
    }

    func sendSupportEmail() {
        guard MFMailComposeViewController.canSendMail() else {
            presentMailFallback()
            return
        }
        let mail = MFMailComposeViewController()
        mail.modalPresentationStyle = .overFullScreen
        mail.mailComposeDelegate = self
        mail.setToRecipients([Strings.mailRecipient])
        present(mail, animated: true)
    }

    func presentMailFallback() {
        if let url = URL(string: "mailto:\(Strings.mailRecipient)"),
           UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
            return
        }
        AlertPresenter.show(
            from: self,
            title: Strings.contactUs,
            message: Strings.mailRecipient,
            actions: [UIAlertAction(title: Strings.ok, style: .default)])
    }
}

// MARK: - UITableViewDataSource, UITableViewDelegate

extension SettingsViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int {
        viewModel.sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.sections[section].options.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        viewModel.sections[section].title
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch viewModel.sections[indexPath.section].options[indexPath.row] {
        case .staticCell(let option):
            let cell = tableView.dequeue(SettingsCell.self, for: indexPath)
            cell.configure(with: option)
            cell.backgroundColor = .systemBackground
            return cell
        case .switchCell(let option):
            let cell = tableView.dequeue(SettingsSwitchCell.self, for: indexPath)
            cell.configure(with: option)
            cell.backgroundColor = .systemBackground
            return cell
        case .stepperCell(let option):
            let cell = tableView.dequeue(SettingsStepperCell.self, for: indexPath)
            cell.configure(with: option)
            cell.backgroundColor = .systemBackground
            return cell
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if case .staticCell(let model) = viewModel.sections[indexPath.section].options[indexPath.row] {
            model.handler()
        }
    }
}

// MARK: - MFMailComposeViewControllerDelegate

extension SettingsViewController: @preconcurrency MFMailComposeViewControllerDelegate {
    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        controller.dismiss(animated: true)
    }
}
