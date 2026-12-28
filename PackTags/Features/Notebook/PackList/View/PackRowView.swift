import SwiftUI
import NeumorphicSwiftUI

struct PackRowView: View {
    private enum Strings {
        static let copy = "Copy".localized()
        static let opensInTheEditor = "Opens the pack in the editor".localized()
    }

    private enum Constants {
        static let textSpacing: CGFloat = 3
        static let buttonSpacing: CGFloat = 10
        static let horizontalPadding: CGFloat = 26
        static let verticalPadding: CGFloat = 10
        static let minimumHeight: CGFloat = 108
        static let mostTagLines = 2
    }

    let row: PackListViewModel.PackRow
    var topCornerRadius: CGFloat = 0
    let onOpen: () -> Void
    let onCopy: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isTextVeryLarge: Bool { dynamicTypeSize.isAccessibilitySize }

    private var spokenFirstTag: String? {
        row.firstTag.map(VoiceOver.readingHashtags(in:))
    }

    var body: some View {
        layout {
            pack
            CopyPackButton(title: Strings.copy, action: onCopy)
                .accessibilityLabel([Strings.copy, spokenFirstTag].compactMap { $0 }.joined(separator: " "))
        }
        .padding(.horizontal, Constants.horizontalPadding)
        .padding(.vertical, Constants.verticalPadding)
        .frame(maxWidth: .infinity, minHeight: Constants.minimumHeight)
        .background(
            Color.bgFillColor,
            in: UnevenRoundedRectangle(topLeadingRadius: topCornerRadius, topTrailingRadius: topCornerRadius))
        .packTagsStyle()
    }

    private var layout: AnyLayout {
        isTextVeryLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Constants.buttonSpacing))
            : AnyLayout(HStackLayout(spacing: Constants.buttonSpacing))
    }

    private var pack: some View {
        VStack(alignment: .leading, spacing: Constants.textSpacing) {
            if let firstTag = row.firstTag {
                Text(firstTag)
                    .font(.headline.bold())
                    .foregroundStyle(Color.titleText)
                    .lineLimit(isTextVeryLarge ? nil : Constants.mostTagLines)
            }
            Text(row.count)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([spokenFirstTag, row.count].compactMap { $0 }.joined(separator: ", "))
        .accessibilityHint(Strings.opensInTheEditor)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, onOpen)
    }
}

private struct CopyPackButton: View {
    private enum Constants {
        static let raisedEdge: CGFloat = 10
        static let timeHeldDown: Duration = .milliseconds(200)
    }

    let title: String
    let action: () -> Void

    @State private var isHeldDown = false
    @ScaledMetric(relativeTo: .headline) private var labelWidth: CGFloat = 78
    @ScaledMetric(relativeTo: .headline) private var labelHeight: CGFloat = 36

    private var metrics: NeumorphicMetrics {
        var metrics = NeumorphicMetrics.roundActionButton
        metrics.cornerRadius = (labelHeight + Constants.raisedEdge) / 2
        return metrics
    }

    var body: some View {
        Button(action: holdDownAndAct) {
            Text(title)
                .font(.headline.bold())
                .foregroundStyle(Color.brandAccentForeground)
                .fixedSize()
                .frame(minWidth: labelWidth, minHeight: labelHeight)
        }
        .buttonStyle(PressedInCapsuleStyle(isHeldDown: isHeldDown))
        .neumorphicMetrics(metrics)
    }

    private func holdDownAndAct() {
        isHeldDown = true
        action()
        Task {
            try? await Task.sleep(for: Constants.timeHeldDown)
            isHeldDown = false
        }
    }
}

private struct PressedInCapsuleStyle: ButtonStyle {
    private enum Constants {
        static let edge: CGFloat = 5
        static let pressedScale: CGFloat = 0.94
    }

    let isHeldDown: Bool

    func makeBody(configuration: Configuration) -> some View {
        let isDown = configuration.isPressed || isHeldDown
        Group {
            if isDown {
                configuration.label
                    .padding(Constants.edge)
                    .neumorphicInnerShadow(in: Capsule())
                    .padding(Constants.edge)
            } else {
                NeumorphicButtonStyle().makeBody(configuration: configuration)
            }
        }
        .scaleEffect(isDown ? Constants.pressedScale : 1)
        .animation(.spring(duration: 0.25), value: isDown)
    }
}
