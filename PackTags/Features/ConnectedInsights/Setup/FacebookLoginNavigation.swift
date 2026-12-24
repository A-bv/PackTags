import Foundation

typealias AskToLogIn = @MainActor (_ onLoggedIn: @escaping @MainActor () -> Void) -> Void

struct FacebookLoginNavigation {
    let close: () -> Void
    let didConnect: () -> Void
    let didFindExistingConnection: () -> Void
    let showSetupInfo: () -> Void
}
