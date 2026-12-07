import UIKit
import SwiftUI
import ConnectedInsights

@MainActor
final class FacebookLoginCoordinator {
    private let gateway: any ConnectedInsightsGatewayProtocol
    private let settings: any AppSettingsProtocol

    init(gateway: any ConnectedInsightsGatewayProtocol, settings: any AppSettingsProtocol) {
        self.gateway = gateway
        self.settings = settings
    }

    func start(
        from presenter: UIViewController,
        dismissWhenAlreadyConnected: Bool = true,
        onConnected: (() -> Void)? = nil
    ) {
        let viewModel = FacebookLoginViewModel(gateway: gateway, settings: settings)
        weak var loginScreen: UIViewController?
        let showInfoOverLogin = { [weak self] in
            guard let self, let loginScreen else { return }
            showInfo(from: loginScreen, onClosed: { Task { await viewModel.onAppear() } })
        }
        let view = FacebookLoginView(
            viewModel: viewModel,
            dismissWhenAlreadyConnected: dismissWhenAlreadyConnected,
            onConnected: { [weak presenter] in
                presenter?.dismiss(animated: true) { onConnected?() }
            },
            onClose: { [weak presenter] in
                presenter?.dismiss(animated: true)
            },
            onShowSetupInfo: showInfoOverLogin)
        loginScreen = present(view, from: presenter) { [settings] in
            if !settings.setupInfoShown { showInfoOverLogin() }
        }
    }

    func showInfo(from presenter: UIViewController, onClosed: (() -> Void)? = nil) {
        let view = SetupInfoView(appSettings: settings, onClose: { [weak presenter] in
            presenter?.dismiss(animated: true) { onClosed?() }
        })
        present(view, from: presenter)
    }

    @discardableResult
    private func present(
        _ view: some View,
        from presenter: UIViewController,
        completion: (() -> Void)? = nil
    ) -> UIViewController {
        let host = UIHostingController(rootView: view.neumorphicTheme(.app))
        host.view.backgroundColor = .clear
        host.modalPresentationStyle = .overFullScreen
        host.modalTransitionStyle = .coverVertical
        presenter.present(host, animated: true, completion: completion)
        return host
    }
}
