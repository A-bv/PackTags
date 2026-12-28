struct SettingsStepperOptionModel {
    let title: String
    let systemImageName: String
    let value: Int
    let range: ClosedRange<Int>
    let onChange: (Int) -> Void

    func value(_ value: Int, steppedBy amount: Int) -> Int? {
        let stepped = value + amount
        return range.contains(stepped) ? stepped : nil
    }
}
