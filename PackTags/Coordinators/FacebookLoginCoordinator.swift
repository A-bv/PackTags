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
        weak var loginScreen: UIViewController?
        weak var loginViewModel: FacebookLoginViewModel?
        let showInfoOverLogin: () -> Void = { [weak self] in
            guard let self, let loginScreen else { return }
            showInfo(from: loginScreen, onClosed: { Task { await loginViewModel?.onAppear() } })
        }
        let finishConnected: () -> Void = { [weak presenter] in
            presenter?.dismiss(animated: true) { onConnected?() }
        }
        let navigation = FacebookLoginNavigation(
            close: { [weak presenter] in presenter?.dismiss(animated: true) },
            didConnect: finishConnected,
            didFindExistingConnection: { if dismissWhenAlreadyConnected { finishConnected() } },
            showSetupInfo: showInfoOverLogin)
        let viewModel = FacebookLoginViewModel(
            gateway: gateway,
            settings: settings,
            navigation: navigation,
            facebookSessionService: FacebookSessionService(),
            tracking: AppTrackingAuthorizer())
        loginViewModel = viewModel
        let view = FacebookLoginView(viewModel: viewModel)
        loginScreen = present(view, from: presenter) { [settings] in
            if !settings.setupInfoShown { showInfoOverLogin() }
        }
    }

    func showInfo(from presenter: UIViewController, onClosed: (() -> Void)? = nil) {
        settings.setupInfoShown = true
        let view = SetupInfoView(onClose: { [weak presenter] in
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
