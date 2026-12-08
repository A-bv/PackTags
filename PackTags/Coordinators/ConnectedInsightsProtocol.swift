import UIKit

@MainActor
protocol ConnectedInsightsProtocol: AnyObject {
    func open(_ destination: ConnectedInsightsDestination, from presenter: UIViewController, onClose: @escaping () -> Void)
}

extension ConnectedInsightsProtocol {
    func open(_ destination: ConnectedInsightsDestination, from presenter: UIViewController) {
        open(destination, from: presenter, onClose: {})
    }
}
