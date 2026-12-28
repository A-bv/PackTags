import Foundation

enum SettingsOptionType {
    case staticCell(model: SettingsOptionModel)
    case switchCell(model: SettingsSwitchOptionModel)
    case stepperCell(model: SettingsStepperOptionModel)

    var title: String {
        switch self {
        case .staticCell(let model): return model.title
        case .switchCell(let model): return model.title
        case .stepperCell(let model): return model.title
        }
    }
}
