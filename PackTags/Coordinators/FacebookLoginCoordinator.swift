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
        let view = FacebookLoginView(
            viewModel: viewModel,
            appSettings: settings,
            dismissWhenAlreadyConnected: dismissWhenAlreadyConnected,
            onConnected: { [weak presenter] in
                presenter?.dismiss(animated: true) { onConnected?() }
            },
            onClose: { [weak presenter] in
                presenter?.dismiss(animated: true)
            })
        present(view, from: presenter)
    }

    func showInfo(from presenter: UIViewController) {
        let view = SetupInfoView(appSettings: settings, onClose: { [weak presenter] in
            presenter?.dismiss(animated: true)
        })
        present(view, from: presenter)
    }

    private func present(_ view: some View, from presenter: UIViewController) {
        let host = UIHostingController(rootView: view.neumorphicTheme(.app))
        host.view.backgroundColor = .clear
        host.modalPresentationStyle = .overFullScreen
        host.modalTransitionStyle = .coverVertical
        presenter.present(host, animated: true)
    }
}
