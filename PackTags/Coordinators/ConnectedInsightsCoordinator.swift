import UIKit
import SwiftUI
import ConnectedInsights

@MainActor
final class ConnectedInsightsCoordinator: ConnectedInsightsProtocol {
    private let gateway: any ConnectedInsightsGatewayProtocol
    private let fbLogin: FacebookLoginCoordinator
    private let hashtagRepository: any HashtagRepositoryProtocol
    private let themeRepository: any ThemeRepositoryProtocol

    init(
        settings: any AppSettingsProtocol,
        gateway: any ConnectedInsightsGatewayProtocol,
        hashtagRepository: any HashtagRepositoryProtocol,
        themeRepository: any ThemeRepositoryProtocol
    ) {
        self.gateway = gateway
        self.hashtagRepository = hashtagRepository
        self.themeRepository = themeRepository
        self.fbLogin = FacebookLoginCoordinator(gateway: gateway, settings: settings)
    }

    func open(_ destination: ConnectedInsightsDestination, from presenter: UIViewController, onClose: @escaping () -> Void) {
        switch destination {
        case .analytics, .smartG:
            openFeature(destination, from: presenter, onClose: onClose)
        case .setup:
            fbLogin.start(from: presenter, dismissWhenAlreadyConnected: false)
        case .setupInfo:
            fbLogin.showInfo(from: presenter)
        }
    }

    private func openFeature(
        _ destination: ConnectedInsightsDestination,
        from presenter: UIViewController,
        onClose: @escaping () -> Void
    ) {
        switch gateway.accessState() {
        case .ready:
            AppLogger.insights.info("Access ready; presenting \(String(describing: destination), privacy: .public).")
            presentFeature(destination, from: presenter, onClose: onClose)
        case .needsSetup(let error):
            AppLogger.insights.info("\(error.localizedDescription, privacy: .private) Presenting setup flow for \(String(describing: destination), privacy: .public).")
            fbLogin.start(from: presenter) { [weak self] in
                self?.presentFeature(destination, from: presenter, onClose: onClose)
            }
        }
    }

    private func presentFeature(
        _ destination: ConnectedInsightsDestination,
        from presenter: UIViewController,
        onClose: @escaping () -> Void
    ) {
        switch destination {
        case .analytics:
            let viewModel = AnalyticsViewModel(gateway: gateway, askToLogIn: askToLogIn(overTheScreenOf: presenter))
            present(AnalyticsView(viewModel: viewModel).onDisappear(perform: onClose), from: presenter)
        case .smartG:
            let viewModel = SmartGViewModel(
                gateway: gateway,
                hashtagRepository: hashtagRepository,
                clipboard: UIPasteboard.general,
                themeRepository: themeRepository,
                askToLogIn: askToLogIn(overTheScreenOf: presenter))
            present(SmartGView(viewModel: viewModel).onDisappear(perform: onClose), from: presenter)
        default:
            return
        }
    }

    private func askToLogIn(overTheScreenOf presenter: UIViewController) -> AskToLogIn {
        { [weak self, weak presenter] onLoggedIn in
            guard let screen = presenter?.presentedViewController else { return }
            self?.fbLogin.start(from: screen, onConnected: onLoggedIn)
        }
    }

    private func present(_ view: some View, from presenter: UIViewController) {
        let host = UIHostingController(rootView: view.neumorphicTheme(.app))
        host.modalPresentationStyle = .overFullScreen
        host.modalTransitionStyle = .coverVertical
        host.view.accessibilityViewIsModal = true
        presenter.present(host, animated: true)
    }
}
