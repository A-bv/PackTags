import SwiftUI
import NeumorphicSwiftUI

struct SettingsView: View {
    private enum Constants {
        static let rowHeight: CGFloat = 60
        static let rowPadding: CGFloat = 8
        static let titlePadding: CGFloat = 4
        static let topMargin: CGFloat = 12
    }

    private enum Strings {
        static let title = "Settings".localized()
        static let subtitle = "Account, hashtags and help".localized()
        static let close = "Close settings".localized()
    }

    let viewModel: SettingsViewModel
    let onClose: () -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    var body: some View {
        VStack(spacing: 0) {
            header
            sections
        }
        .background(Color.bgFillColor.ignoresSafeArea())
    }

    private var header: some View {
        ScreenHeader(
            title: Strings.title,
            subtitle: Strings.subtitle,
            leading: {},
            trailing: { CircleCloseButton(accessibilityLabel: Strings.close, action: onClose) })
    }

    private var sections: some View {
        List(viewModel.sections(hidingTheNotebook: isVoiceOverOn), id: \.title) { section in
            Section {
                ForEach(section.options, id: \.title) { option in
                    row(for: option)
                }
                .listRowInsets(EdgeInsets(
                    top: Constants.rowPadding,
                    leading: ScreenLayout.margin,
                    bottom: Constants.rowPadding,
                    trailing: ScreenLayout.margin))
                .listRowBackground(Color.bgFillColor)
                .listRowSeparator(.hidden)
            } header: {
                title(of: section)
            }
            .listSectionSeparator(.hidden)
        }
        .listStyle(.grouped)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, Constants.topMargin, for: .scrollContent)
        .environment(\.defaultMinListRowHeight, Constants.rowHeight)
    }

    private func title(of section: SettingsSectionModel) -> some View {
        Text(section.title)
            .font(.sectionTitle)
            .foregroundColor(.titleText)
            .textCase(nil)
            .padding(.bottom, Constants.titlePadding)
            .listRowInsets(EdgeInsets(top: 0, leading: ScreenLayout.margin, bottom: 0, trailing: ScreenLayout.margin))
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func row(for option: SettingsOptionType) -> some View {
        switch option {
        case .staticCell(let model):
            SettingsLinkRow(model: model)
        case .switchCell(let model):
            SettingsSwitchRow(model: model)
        case .stepperCell(let model):
            SettingsStepperRow(model: model)
        }
    }
}
