struct SettingsSwitchOptionModel {
    let title: String
    let systemImageName: String
    var isOn: Bool
    let onToggle: (Bool) -> Void
}
