import UIKit

struct SettingsStepperOptionModel {
    let title: String
    let iconBackgroundColor: UIColor
    let value: Int
    let range: ClosedRange<Int>
    let onChange: (Int) -> Void
}
