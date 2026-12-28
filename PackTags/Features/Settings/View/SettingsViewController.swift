import UIKit
import SwiftUI
import SafariServices
import MessageUI
import NeumorphicSwiftUI

final class SettingsViewController: UIViewController {
    private enum Strings {
        static let settingsTitle = "Settings".localized()
        static let instagram = "Instagram".localized()
        static let mailRecipient = "packtagsapp@gmail.com"
        static let contactUs = "Contact Us".localized()
        static let ok = "Ok".localized()
    }

    private let viewModel: SettingsViewModel

    init(viewModel: SettingsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Strings.settingsTitle
        view.backgroundColor = .colorBkgd
        useThePageColorForTheNavigationBar()
        viewModel.onViewEvent = { [weak self] event in self?.handle(event) }
        showSettings()
    }

    private func showSettings() {
        let host = UIHostingController(rootView: SettingsView(viewModel: viewModel).neumorphicTheme(.app))
        host.view.backgroundColor = .clear
        addChild(host)
        view.addSubview(host.view)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.didMove(toParent: self)
    }

    private func useThePageColorForTheNavigationBar() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .colorBkgd
        appearance.shadowColor = .clear
        navigationItem.standardAppearance = appearance
        navigationItem.scrollEdgeAppearance = appearance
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

// MARK: - MFMailComposeViewControllerDelegate

extension SettingsViewController: @preconcurrency MFMailComposeViewControllerDelegate {
    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        controller.dismiss(animated: true)
    }
}
