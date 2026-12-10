import UIKit
import StoreKit

struct ReviewPromptPolicy {

    private enum Constants {
        static let minimumLaunches = 7
    }

    private let store: any ReviewPromptStoreProtocol
    private let presentReview: @MainActor () -> Bool

    init(
        store: any ReviewPromptStoreProtocol,
        presentReview: @MainActor @escaping () -> Bool = ReviewPromptPolicy.presentStoreKitReview
    ) {
        self.store = store
        self.presentReview = presentReview
    }

    func registerLaunch() {
        store.incrementLaunchCount()
    }

    @MainActor
    func promptIfEarned() {
        guard
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
            eligible(version: version)
        else { return }

        if presentReview() {
            store.lastPromptedVersion = version
        }
    }

    private func eligible(version: String) -> Bool {
        store.launchCount > Constants.minimumLaunches && version != store.lastPromptedVersion
    }

    @MainActor
    private static func presentStoreKitReview() -> Bool {
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        else { return false }
        AppStore.requestReview(in: scene)
        return true
    }
}
