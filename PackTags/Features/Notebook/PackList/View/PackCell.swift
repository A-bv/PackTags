import SwiftUI
import UIKit

final class PackCell: UITableViewCell, ReusableCellProtocol {
    func show(_ row: PackRowView) {
        backgroundColor = .clear
        selectionStyle = .none
        contentConfiguration = UIHostingConfiguration { row }
            .margins(.all, 0)
    }
}
