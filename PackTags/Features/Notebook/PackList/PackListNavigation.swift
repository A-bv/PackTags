import Foundation

struct PackListNavigation {
    let editTheme: (_ theme: Theme, _ highlightedPack: String?, _ onClose: @escaping (_ saved: Bool) -> Void) -> Void
}
