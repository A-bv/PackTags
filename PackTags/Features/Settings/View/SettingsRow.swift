import SwiftUI
import NeumorphicSwiftUI

struct SettingsRowLabel: View {
    private enum Constants {
        static let symbolSpacing: CGFloat = 14
    }

    let title: String
    let systemImageName: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: Constants.symbolSpacing) {
            if !dynamicTypeSize.isAccessibilitySize {
                InsetSymbol(systemName: systemImageName)
            }
            Text(title)
                .font(.body.weight(.medium))
                .foregroundColor(.titleText)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SettingsLinkRow: View {
    let model: SettingsOptionModel

    var body: some View {
        Button(action: model.handler) {
            SettingsRowLabel(title: model.title, systemImageName: model.systemImageName)
        }
        .buttonStyle(RowButtonStyle())
    }
}

struct SettingsSwitchRow: View {
    let model: SettingsSwitchOptionModel
    @State private var isOn: Bool

    init(model: SettingsSwitchOptionModel) {
        self.model = model
        _isOn = State(initialValue: model.isOn)
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            SettingsRowLabel(title: model.title, systemImageName: model.systemImageName)
        }
        .toggleStyle(CarvedSwitchToggleStyle())
        .onChange(of: isOn) { _, isOn in
            model.onToggle(isOn)
            Haptics.select()
        }
    }
}

struct SettingsStepperRow: View {
    private enum Constants {
        static let narrowestValue: CGFloat = 26
        static let valueSpacing: CGFloat = 2
    }

    let model: SettingsStepperOptionModel
    @State private var value: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(model: SettingsStepperOptionModel) {
        self.model = model
        _value = State(initialValue: model.value)
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout())
    }

    var body: some View {
        layout {
            SettingsRowLabel(title: model.title, systemImageName: model.systemImageName)
            HStack(spacing: Constants.valueSpacing) {
                stepButton("minus", by: -1)
                Text(value, format: .number)
                    .font(.body.weight(.bold))
                    .monospacedDigit()
                    .foregroundColor(.titleText)
                    .contentTransition(.numericText(value: Double(value)))
                    .frame(minWidth: Constants.narrowestValue)
                stepButton("plus", by: 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.title)
        .accessibilityValue(String(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: change(by: 1)
            case .decrement: change(by: -1)
            @unknown default: break
            }
        }
    }

    private func stepButton(_ systemName: String, by amount: Int) -> some View {
        let canStep = model.value(value, steppedBy: amount) != nil
        return Button { withAnimation(.snappy) { change(by: amount) } } label: {
            SmallRoundSymbol(systemName: systemName, isEnabled: canStep)
        }
        .buttonStyle(RoundActionButtonStyle())
        .neumorphicMetrics(.smallRoundButton)
        .buttonRepeatBehavior(.enabled)
        .disabled(!canStep)
    }

    private func change(by amount: Int) {
        guard let stepped = model.value(value, steppedBy: amount) else { return }
        value = stepped
        model.onChange(value)
        Haptics.tapLightly()
    }
}
