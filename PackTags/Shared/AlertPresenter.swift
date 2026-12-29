import UIKit
import SafariServices

@MainActor
enum AlertPresenter {
    private enum Links {
        static let settingsTricksAndTipsUrl = "https://sites.google.com/view/packtags-tricks-tips/accueil"
    }

    private enum Strings {
        static let cancel = "Cancel".localized()
        static let done = "Done".localized()
        static let discoverPacktagsWithTricksAndTips = "Discover PackTags and its features with \"Tricks & Tips\" in settings.".localized()
        static let viewLater = "View later".localized()
        static let letsGo = "Let's go!".localized()
        static let tricksAndTips = "Tricks & Tips".localized()
        static let ok = "Ok".localized()
        static let saveErrorTitle = "Couldn't save".localized()
        static let saveErrorMessage = "Your changes weren't saved. Please try again.".localized()
        static let discardTitle = "Discard changes?".localized()
        static let discardMessage = "Your changes won't be saved.".localized()
        static let discard = "Discard".localized()
        static let keepEditing = "Keep editing".localized()
        static let storeErrorTitle = "Couldn't open your data".localized()
        // swiftlint:disable:next line_length
        static let storeErrorMessage = "Your saved packs couldn't be loaded. You can reset the app's data to recover, which permanently removes saved packs, or close this and try again later.".localized()
        static let resetData = "Reset data".localized()
        static let storeResetTitle = "Data reset".localized()
        static let storeResetMessage = "You can create themes again.".localized()
    }

    private static let hintColor = UIColor.label.withAlphaComponent(0.6)

    static func show(
        from presenter: UIViewController,
        title: String,
        message: String,
        actions: [UIAlertAction],
        preferred: UIAlertAction? = nil
    ) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        actions.forEach(alert.addAction)
        alert.preferredAction = preferred
        presenter.present(alert, animated: true)
    }

    static func showTextInputAlert(
        from presenter: UIViewController,
        title: String,
        message: String,
        placeholder: String,
        text: String = "",
        contentType: UITextContentType? = nil,
        completion: @escaping (String) -> Void
    ) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)

        let save = UIAlertAction(title: Strings.done, style: .default) { _ in
            completion(alert.textFields?.first?.text ?? "")
        }
        save.isEnabled = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        alert.addAction(UIAlertAction(title: Strings.cancel, style: .cancel))
        alert.addAction(save)
        alert.addTextField { textField in
            textField.attributedPlaceholder = NSAttributedString(
                string: placeholder,
                attributes: [.foregroundColor: hintColor])
            textField.text = text
            textField.textContentType = contentType
            textField.addAction(UIAction { _ in
                let text = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                save.isEnabled = !text.isEmpty
            }, for: .editingChanged)
        }
        presenter.present(alert, animated: true)
    }

    static func showFirstTimeTipsAlert(from presenter: UIViewController) {
        let viewLater = UIAlertAction(title: Strings.viewLater, style: .default)
        let letsGo = UIAlertAction(title: Strings.letsGo, style: .default) { _ in
            guard let url = URL(string: Links.settingsTricksAndTipsUrl) else { return }
            presenter.present(SFSafariViewController(url: url), animated: true)
        }
        show(
            from: presenter,
            title: Strings.tricksAndTips,
            message: "\n" + Strings.discoverPacktagsWithTricksAndTips,
            actions: [viewLater, letsGo],
            preferred: letsGo)
    }

    static func showStoreLoadError(from presenter: UIViewController, onReset: @escaping () -> Void) {
        let reset = UIAlertAction(title: Strings.resetData, style: .destructive) { _ in onReset() }
        let cancel = UIAlertAction(title: Strings.cancel, style: .cancel)
        show(
            from: presenter,
            title: Strings.storeErrorTitle,
            message: Strings.storeErrorMessage,
            actions: [cancel, reset])
    }

    static func showStoreResetConfirmation(from presenter: UIViewController) {
        show(
            from: presenter,
            title: Strings.storeResetTitle,
            message: Strings.storeResetMessage,
            actions: [UIAlertAction(title: Strings.ok, style: .default)])
    }

    static func showDiscardChanges(from presenter: UIViewController, onDiscard: @escaping () -> Void) {
        show(
            from: presenter,
            title: Strings.discardTitle,
            message: Strings.discardMessage,
            actions: [
                UIAlertAction(title: Strings.keepEditing, style: .cancel),
                UIAlertAction(title: Strings.discard, style: .destructive) { _ in onDiscard() }
            ])
    }

    static func showSaveError(from presenter: UIViewController) {
        showMessage(
            from: presenter.presentedViewController ?? presenter,
            title: Strings.saveErrorTitle,
            message: Strings.saveErrorMessage)
    }

    static func showMessage(from presenter: UIViewController, title: String, message: String) {
        show(
            from: presenter,
            title: title,
            message: message,
            actions: [UIAlertAction(title: Strings.ok, style: .default)])
    }
}
