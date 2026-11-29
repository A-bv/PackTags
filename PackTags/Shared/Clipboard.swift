import UIKit

protocol ClipboardProtocol: AnyObject {
    var string: String? { get set }
}

extension UIPasteboard: ClipboardProtocol {}
