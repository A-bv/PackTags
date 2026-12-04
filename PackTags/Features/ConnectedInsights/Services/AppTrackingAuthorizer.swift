import AppTrackingTransparency
import UIKit

struct AppTrackingAuthorizer: AppTrackingAuthorizerProtocol {
    var isAuthorized: Bool {
        ATTrackingManager.trackingAuthorizationStatus == .authorized
    }

    func requestIfNeeded() async -> Bool {
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            await withCheckedContinuation { continuation in
                ATTrackingManager.requestTrackingAuthorization { _ in continuation.resume() }
            }
        }
        return isAuthorized
    }

    func promptOrOpenSettings() async {
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            _ = await requestIfNeeded()
        } else {
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            await UIApplication.shared.open(url)
        }
    }
}
