import Foundation

enum SettingsOptionType {
    case staticCell(model: SettingsOptionModel)
    case switchCell(model: SettingsSwitchOptionModel)
    case stepperCell(model: SettingsStepperOptionModel)
}
