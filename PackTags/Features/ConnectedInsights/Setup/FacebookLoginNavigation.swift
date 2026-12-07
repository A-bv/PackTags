import Foundation

struct FacebookLoginNavigation {
    let close: () -> Void
    let didConnect: () -> Void
    let didFindExistingConnection: () -> Void
    let showSetupInfo: () -> Void
}
