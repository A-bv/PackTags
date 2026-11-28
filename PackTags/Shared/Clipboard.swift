import UIKit

/// Where copied text goes: the system pasteboard in the app, a fake in tests.
protocol ClipboardProtocol: AnyObject {
    var string: String? { get set }
}

extension UIPasteboard: ClipboardProtocol {}
