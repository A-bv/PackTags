import UIKit

protocol ReusableCellProtocol: UITableViewCell {}

extension ReusableCellProtocol {
    static var reuseIdentifier: String { String(describing: self) }
}
