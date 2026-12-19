import SwiftUI
import NeumorphicSwiftUI

struct HeroGaugeView: View {
    let fillFraction: Double
    let averageFraction: Double
    let valueText: String
    let title: String
    let changeText: String
    let spokenSummary: String
    let direction: GaugeComparisonDirection

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    nonisolated static let diameter: CGFloat = 160

    private enum Constants {
        static let diameter = HeroGaugeView.diameter
        static let ringLineWidth: CGFloat = 10
        static let ringInsetFromWellEdge: CGFloat = 12
        static let ringStartRotationDegrees: Double = -90
        static let fullTurnDegrees: Double = 360
        static let ringRadius = diameter / 2 - ringInsetFromWellEdge
        static let averageCutWidth: CGFloat = 3
        static let averageCutLength: CGFloat = ringLineWidth + 2
        static let valueToLabelSpacing: CGFloat = 2
        static let smallestTitleScale: CGFloat = 0.8
        static let smallestValueScale: CGFloat = 0.4
        static let titleInsetFromRing: CGFloat = 8
        static let widthInsideRing = diameter - 2 * (ringInsetFromWellEdge + ringLineWidth + titleInsetFromRing)
        static let changeSymbolSpacing: CGFloat = 2
        static let gradientStart = Color.brandAccentLight
        static let gradientEnd = Color.brandAccentDeep
        static let trackColor = Color.brandAccent.opacity(0.12)
    }

    var body: some View {
        gauge
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenSummary)
    }
}

private extension HeroGaugeView {
    @ViewBuilder
    var gauge: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: Constants.titleInsetFromRing) {
                ring { valueLabel }
                titleLabel
                changeLabel
            }
        } else {
            ring {
                VStack(spacing: Constants.valueToLabelSpacing) {
                    valueLabel
                    titleLabel
                        .lineLimit(1)
                        .minimumScaleFactor(Constants.smallestTitleScale)
                    changeLabel
                }
            }
        }
    }

    func ring(@ViewBuilder center: () -> some View) -> some View {
        ZStack {
            Color.clear
                .neumorphicInnerShadow(in: Circle())
            ringCutAtTheAverage
            center()
                .frame(maxWidth: Constants.widthInsideRing)
        }
        .frame(width: Constants.diameter, height: Constants.diameter)
    }

    var ringCutAtTheAverage: some View {
        ZStack {
            trackRing
            progressRing
            averageCut
                .blendMode(.destinationOut)
        }
        .compositingGroup()
    }

    var trackRing: some View {
        Circle()
            .stroke(Constants.trackColor, lineWidth: Constants.ringLineWidth)
            .padding(Constants.ringInsetFromWellEdge)
    }

    var progressRing: some View {
        Circle()
            .trim(from: 0, to: fillFraction)
            .stroke(
                LinearGradient(Constants.gradientStart, Constants.gradientEnd),
                style: StrokeStyle(lineWidth: Constants.ringLineWidth, lineCap: .round))
            .padding(Constants.ringInsetFromWellEdge)
            .rotationEffect(.degrees(Constants.ringStartRotationDegrees))
    }

    var averageCut: some View {
        Rectangle()
            .frame(width: Constants.averageCutWidth, height: Constants.averageCutLength)
            .offset(y: -Constants.ringRadius)
            .rotationEffect(.degrees(Constants.fullTurnDegrees * averageFraction))
    }

    var valueLabel: some View {
        Text(valueText)
            .font(.largeTitle)
            .fontWeight(.bold)
            .monospacedDigit()
            .foregroundColor(Color(UIColor.label))
            .lineLimit(1)
            .minimumScaleFactor(Constants.smallestValueScale)
    }

    var titleLabel: some View {
        Text(title)
            .font(.footnote)
            .foregroundColor(.secondaryText)
            .multilineTextAlignment(.center)
    }

    var changeLabel: some View {
        HStack(spacing: Constants.changeSymbolSpacing) {
            Image(systemName: changeSymbolName)
            Text(changeText)
        }
        .font(.footnote.weight(.semibold))
        .monospacedDigit()
        .foregroundColor(Color(UIColor.label))
    }

    var changeSymbolName: String {
        switch direction {
        case .above: return "arrow.up"
        case .below: return "arrow.down"
        case .inLine: return "equal"
        }
    }
}

#Preview {
    ZStack {
        Color.bgFillColor.ignoresSafeArea()
        HeroGaugeView(
            fillFraction: 0.67,
            averageFraction: 0.71,
            valueText: "468",
            title: "Latest post",
            changeText: "6%",
            spokenSummary: "Metric: Engagement. Selected post: Latest post. Value for Engagement: 468, 6% below your average",
            direction: .below)
    }
}
