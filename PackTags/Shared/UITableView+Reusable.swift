import UIKit

extension UITableView {
    func register<Cell: ReusableCellProtocol>(_ cellType: Cell.Type) {
        register(cellType, forCellReuseIdentifier: Cell.reuseIdentifier)
    }

    func dequeue<Cell: ReusableCellProtocol>(_ cellType: Cell.Type, for indexPath: IndexPath) -> Cell {
        guard let cell = dequeueReusableCell(withIdentifier: Cell.reuseIdentifier, for: indexPath) as? Cell else {
            fatalError("Could not dequeue \(Cell.self) with identifier \(Cell.reuseIdentifier)")
        }
        return cell
    }
}
