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
        static let tips = "Discover PackTags with \"Tricks & Tips\" in Settings".localized()
        static let viewLater = "View later".localized()
        static let letsGo = "Let's go!".localized()
        static let ok = "Ok".localized()
        static let saveError = "Your changes weren't saved. Please try again.".localized()
        static let discardChanges = "Discard changes?".localized()
        static let discard = "Discard".localized()
        static let keepEditing = "Keep editing".localized()
        static let storeError = "Couldn't load your packs. Try again later. Resetting the data deletes them for good.".localized()
        static let resetData = "Reset data".localized()
        static let storeReset = "Data reset. You can create themes again.".localized()
    }

    private static let hintColor = UIColor.label.withAlphaComponent(0.6)

    static func show(
        from presenter: UIViewController,
        title: String,
        actions: [UIAlertAction],
        preferred: UIAlertAction? = nil
    ) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .alert)
        actions.forEach(alert.addAction)
        alert.preferredAction = preferred
        presenter.present(alert, animated: true)
    }

    static func showTextInputAlert(
        from presenter: UIViewController,
        title: String,
        placeholder: String,
        text: String = "",
        contentType: UITextContentType? = nil,
        completion: @escaping (String) -> Void
    ) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .alert)

        let save = UIAlertAction(title: Strings.done, style: .default) { _ in
            completion(alert.textFields?.first?.text ?? "")
        }
        save.isEnabled = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        alert.addAction(UIAlertAction(title: Strings.cancel, style: .cancel))
        alert.addAction(save)
        alert.preferredAction = save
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
            title: Strings.tips,
            actions: [viewLater, letsGo],
            preferred: letsGo)
    }

    static func showStoreLoadError(from presenter: UIViewController, onReset: @escaping () -> Void) {
        let reset = UIAlertAction(title: Strings.resetData, style: .default) { _ in onReset() }
        let cancel = UIAlertAction(title: Strings.cancel, style: .cancel)
        show(
            from: presenter,
            title: Strings.storeError,
            actions: [cancel, reset],
            preferred: cancel)
    }

    static func showStoreResetConfirmation(from presenter: UIViewController) {
        show(
            from: presenter,
            title: Strings.storeReset,
            actions: [UIAlertAction(title: Strings.ok, style: .default)])
    }

    static func showDiscardChanges(from presenter: UIViewController, onDiscard: @escaping () -> Void) {
        let keepEditing = UIAlertAction(title: Strings.keepEditing, style: .cancel)
        let discard = UIAlertAction(title: Strings.discard, style: .default) { _ in onDiscard() }
        show(
            from: presenter,
            title: Strings.discardChanges,
            actions: [keepEditing, discard],
            preferred: keepEditing)
    }

    static func showSaveError(from presenter: UIViewController) {
        showMessage(
            from: presenter.presentedViewController ?? presenter,
            title: Strings.saveError)
    }

    static func showMessage(from presenter: UIViewController, title: String) {
        show(
            from: presenter,
            title: title,
            actions: [UIAlertAction(title: Strings.ok, style: .default)])
    }
}
