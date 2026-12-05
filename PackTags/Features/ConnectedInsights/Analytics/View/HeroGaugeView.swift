import SwiftUI
import NeumorphicSwiftUI

struct HeroGaugeView: View {
    let fillFraction: Double
    let averageFraction: Double
    let valueText: String
    let title: String
    let comparisonText: String
    let averageText: String
    let direction: GaugeComparisonDirection

    private enum Constants {
        static let diameter: CGFloat = 176
        static let ringLineWidth: CGFloat = 11
        static let ringInsetFromWellEdge: CGFloat = 16
        static let ringStartRotationDegrees: Double = -90
        static let fullTurnDegrees: Double = 360
        static let ringRadius = diameter / 2 - ringInsetFromWellEdge
        static let averageLineWidth: CGFloat = 2.5
        static let averageLineLength: CGFloat = ringLineWidth + 12
        static let averageLineFadedEndOpacity: CGFloat = 0
        static let averageLineGlowOpacity: CGFloat = 0.55
        static let averageLineGlowRadius: CGFloat = 3
        static let ringToComparisonSpacing: CGFloat = 12
        static let valueToLabelSpacing: CGFloat = 6
        static let metricLabelTracking: CGFloat = 2
        static let smallestTitleScale: CGFloat = 0.6
        static let titleInsetFromRing: CGFloat = 8
        static let widthInsideRing = diameter - 2 * (ringInsetFromWellEdge + ringLineWidth + titleInsetFromRing)
        static let comparisonSpacing: CGFloat = 10
        static let comparisonTextSpacing: CGFloat = 2
        static let badgeDiameter: CGFloat = 32
        static let gradientStart = Color.brandAccentLight
        static let gradientEnd = Color.brandAccentDeep
        static let trackColor = Color.brandAccent.opacity(0.12)
    }

    var body: some View {
        VStack(spacing: Constants.ringToComparisonSpacing) {
            ring
            comparisonRow
        }
        .accessibilityElement(children: .combine)
    }
}

private extension HeroGaugeView {
    var ring: some View {
        ZStack {
            Color.clear
                .neumorphicInnerShadow(in: Circle())
            trackRing
            progressRing
            averageMarker
            centerContent
        }
        .frame(width: Constants.diameter, height: Constants.diameter)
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

    var averageMarker: some View {
        Capsule()
            .fill(averageLineFadingAtBothEnds)
            .frame(width: Constants.averageLineWidth, height: Constants.averageLineLength)
            .shadow(
                color: Color.brandAccent.opacity(Constants.averageLineGlowOpacity),
                radius: Constants.averageLineGlowRadius)
            .offset(y: -Constants.ringRadius)
            .rotationEffect(.degrees(Constants.fullTurnDegrees * averageFraction))
    }

    var averageLineFadingAtBothEnds: LinearGradient {
        let fadedEnd = Color.white.opacity(Constants.averageLineFadedEndOpacity)
        return LinearGradient(colors: [fadedEnd, .white, .white, fadedEnd], startPoint: .top, endPoint: .bottom)
    }

    var centerContent: some View {
        VStack(spacing: Constants.valueToLabelSpacing) {
            Text(valueText)
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(Color(UIColor.label))
            Text(title.uppercased())
                .font(.caption)
                .fontWeight(.semibold)
                .tracking(Constants.metricLabelTracking)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(Constants.smallestTitleScale)
                .frame(maxWidth: Constants.widthInsideRing)
        }
    }

    var comparisonRow: some View {
        HStack(spacing: Constants.comparisonSpacing) {
            comparisonBadge
            VStack(alignment: .leading, spacing: Constants.comparisonTextSpacing) {
                Text(comparisonText)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(Color(UIColor.label))
                Text(averageText)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }

    var comparisonBadge: some View {
        Image(systemName: comparisonSymbolName)
            .font(.footnote.weight(.bold))
            .foregroundColor(comparisonColor)
            .frame(width: Constants.badgeDiameter, height: Constants.badgeDiameter)
            .neumorphicInnerShadow(in: Circle())
    }

    var comparisonSymbolName: String {
        switch direction {
        case .above: return "arrow.up"
        case .below: return "arrow.down"
        case .inLine: return "equal"
        }
    }

    var comparisonColor: Color {
        switch direction {
        case .above: return .green
        case .below: return .red
        case .inLine: return .secondary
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
            comparisonText: "6% below your average",
            averageText: "your average  498",
            direction: .below)
    }
}
