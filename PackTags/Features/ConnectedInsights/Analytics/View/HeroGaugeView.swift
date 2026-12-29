import SwiftUI
import NeumorphicSwiftUI

struct HeroGaugeView: View {
    let fillFraction: Double
    let averageFraction: Double
    let valueText: String
    let title: String
    let changeText: String
    let spokenSummary: String
    let direction: GaugeComparisonDirection?
    let diameter: CGFloat

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var valueSize: CGFloat = 42

    private enum Constants {
        static let designedDiameter: CGFloat = 184
        static let ringLineWidth: CGFloat = 15
        static let ringInsetFromEdge: CGFloat = 15
        static let ringStartRotationDegrees: Double = -90
        static let fullTurnDegrees: Double = 360
        static let ringRadius = designedDiameter / 2 - ringInsetFromEdge
        static let averageCutWidth: CGFloat = 3
        static let averageCutLength: CGFloat = ringLineWidth + 2
        static let valueToLabelSpacing: CGFloat = 2
        static let smallestTitleScale: CGFloat = 0.8
        static let smallestValueScale: CGFloat = 0.4
        static let titleInsetFromRing: CGFloat = 8
        static let widthInsideRing = designedDiameter - 2 * (ringInsetFromEdge + ringLineWidth + titleInsetFromRing)
        static let widestChangeInsideRing: CGFloat = 72
        static let smallestChangeScale: CGFloat = 0.6
        static let changeSymbolSpacing: CGFloat = 2
        static let gradientStart = Color.brandAccentDeep
        static let gradientEnd = Color.brandAccentLight
        static let trackColor = Color.brandAccentForeground.opacity(0.14)
    }

    var body: some View {
        gauge
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenSummary)
    }
}

private extension HeroGaugeView {
    func scaled(_ designedLength: CGFloat) -> CGFloat {
        designedLength * diameter / Constants.designedDiameter
    }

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
                        .lineLimit(1)
                        .minimumScaleFactor(Constants.smallestChangeScale)
                        .frame(maxWidth: scaled(Constants.widestChangeInsideRing))
                }
            }
        }
    }

    func ring(@ViewBuilder center: () -> some View) -> some View {
        ZStack {
            Circle()
                .fill(LinearGradient(.mphStart, .mphEnd))
                .neumorphicShadow()
                .neumorphicMetrics(.gauge)
            ringCutAtTheAverage
            center()
                .frame(maxWidth: scaled(Constants.widthInsideRing))
        }
        .frame(width: diameter, height: diameter)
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
            .stroke(Constants.trackColor, lineWidth: scaled(Constants.ringLineWidth))
            .padding(scaled(Constants.ringInsetFromEdge))
    }

    var progressRing: some View {
        Circle()
            .trim(from: 0, to: fillFraction)
            .stroke(
                LinearGradient(Constants.gradientStart, Constants.gradientEnd),
                style: StrokeStyle(lineWidth: scaled(Constants.ringLineWidth), lineCap: .round))
            .padding(scaled(Constants.ringInsetFromEdge))
            .rotationEffect(.degrees(Constants.ringStartRotationDegrees))
    }

    var averageCut: some View {
        Rectangle()
            .frame(width: Constants.averageCutWidth, height: scaled(Constants.averageCutLength))
            .offset(y: -scaled(Constants.ringRadius))
            .rotationEffect(.degrees(Constants.fullTurnDegrees * averageFraction))
    }

    var valueLabel: some View {
        Text(valueText)
            .font(.system(size: scaled(valueSize), weight: .heavy))
            .monospacedDigit()
            .foregroundColor(.titleText)
            .lineLimit(1)
            .minimumScaleFactor(Constants.smallestValueScale)
    }

    var titleLabel: some View {
        Text(title)
            .font(.footnote.weight(.medium))
            .foregroundColor(.secondaryText)
            .multilineTextAlignment(.center)
    }

    var changeLabel: some View {
        HStack(spacing: Constants.changeSymbolSpacing) {
            if let changeSymbolName { Image(systemName: changeSymbolName) }
            Text(changeText)
        }
        .font(.footnote.weight(.bold))
        .monospacedDigit()
        .foregroundColor(.titleText)
    }

    var changeSymbolName: String? {
        switch direction {
        case .above: return "arrow.up"
        case .below: return "arrow.down"
        case .inLine: return "equal"
        case nil: return nil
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
            direction: .below,
            diameter: 184)
    }
}
