import Foundation

final class QuantityPickerViewModel {
    private enum Constants {
        static let quantities = Array((5...30).reversed())
    }

    private var appSettings: any AppSettingsProtocol

    init(appSettings: any AppSettingsProtocol) {
        self.appSettings = appSettings
    }

    var quantityCount: Int { Constants.quantities.count }

    var selectedIndex: Int {
        Constants.quantities.firstIndex(of: appSettings.tagsPerPack) ?? 0
    }

    func title(at index: Int) -> String {
        String(Constants.quantities[index])
    }

    func select(at index: Int) {
        guard Constants.quantities.indices.contains(index) else { return }
        appSettings.tagsPerPack = Constants.quantities[index]
    }
}
