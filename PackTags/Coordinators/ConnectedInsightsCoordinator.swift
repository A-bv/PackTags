import UIKit
import SwiftUI
import ConnectedInsights

@MainActor
final class ConnectedInsightsCoordinator: ConnectedInsightsProtocol {
    private let gateway: any ConnectedInsightsGatewayProtocol
    private let fbLogin: FacebookLoginCoordinator
    private let hashtagRepository: any HashtagRepositoryProtocol

    init(
        settings: any AppSettingsProtocol,
        gateway: any ConnectedInsightsGatewayProtocol,
        hashtagRepository: any HashtagRepositoryProtocol
    ) {
        self.gateway = gateway
        self.hashtagRepository = hashtagRepository
        self.fbLogin = FacebookLoginCoordinator(gateway: gateway, settings: settings)
    }

    func open(_ destination: ConnectedInsightsDestination, from presenter: UIViewController) {
        switch destination {
        case .analytics, .smartG:
            openFeature(destination, from: presenter)
        case .setup:
            fbLogin.start(from: presenter, dismissWhenAlreadyConnected: false)
        case .setupInfo:
            fbLogin.showInfo(from: presenter)
        }
    }

    private func openFeature(_ destination: ConnectedInsightsDestination, from presenter: UIViewController) {
        switch gateway.accessState() {
        case .ready:
            AppLogger.insights.info("Access ready; presenting \(String(describing: destination), privacy: .public).")
            presentFeature(destination, from: presenter)
        case .needsSetup(let error):
            AppLogger.insights.info("\(error.localizedDescription, privacy: .private) Presenting setup flow for \(String(describing: destination), privacy: .public).")
            fbLogin.start(from: presenter) { [weak self] in
                self?.presentFeature(destination, from: presenter)
            }
        }
    }

    private func presentFeature(_ destination: ConnectedInsightsDestination, from presenter: UIViewController) {
        switch destination {
        case .analytics:
            present(AnalyticsView(viewModel: AnalyticsViewModel(gateway: gateway)), from: presenter)
        case .smartG:
            present(
                SmartGView(viewModel: SmartGViewModel(gateway: gateway, hashtagRepository: hashtagRepository, clipboard: UIPasteboard.general)),
                from: presenter)
        default:
            return
        }
    }

    private func present(_ view: some View, from presenter: UIViewController) {
        let host = UIHostingController(rootView: view.neumorphicTheme(.app))
        host.modalPresentationStyle = .overFullScreen
        host.modalTransitionStyle = .coverVertical
        presenter.present(host, animated: true)
    }
}
