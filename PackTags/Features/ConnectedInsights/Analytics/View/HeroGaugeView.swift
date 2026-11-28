import SwiftUI
import NeumorphicSwiftUI

struct HeroGaugeView: View {
    let value: Double
    let average: Double
    let maxValue: Double
    let metricTitle: String
    let isRate: Bool
    let comparison: GaugeComparison

    private enum Strings {
        static let aboveAverage = "above your average".localized()
        static let belowAverage = "below your average".localized()
        static let inLineWithAverage = "in line with your average".localized()
        static let yourAverage = "your average".localized()
    }

    private enum Constants {
        static let diameter: CGFloat = 176
        static let ringLineWidth: CGFloat = 11
        static let ringInsetFromWellEdge: CGFloat = 16
        static let ringStartRotationDegrees: Double = -90
        static let ringToComparisonSpacing: CGFloat = 12
        static let valueToLabelSpacing: CGFloat = 6
        static let metricLabelTracking: CGFloat = 2
        static let comparisonSpacing: CGFloat = 10
        static let comparisonTextSpacing: CGFloat = 2
        static let badgeDiameter: CGFloat = 32
        static let gradientStart = Color.brandAccentLight
        static let gradientEnd = Color.brandAccentDeep
        static let trackColor = Color.brandAccent.opacity(0.12)
    }

    private var filledFraction: CGFloat {
        guard maxValue > 0 else { return 0 }
        return CGFloat(min(value / maxValue, 1))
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
            .trim(from: 0, to: filledFraction)
            .stroke(
                LinearGradient(Constants.gradientStart, Constants.gradientEnd),
                style: StrokeStyle(lineWidth: Constants.ringLineWidth, lineCap: .round))
            .padding(Constants.ringInsetFromWellEdge)
            .rotationEffect(.degrees(Constants.ringStartRotationDegrees))
    }

    var centerContent: some View {
        VStack(spacing: Constants.valueToLabelSpacing) {
            Text(MetricFormatter.text(for: value, isRate: isRate))
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(Color(UIColor.label))
            Text(metricTitle.uppercased())
                .font(.caption)
                .fontWeight(.semibold)
                .tracking(Constants.metricLabelTracking)
                .foregroundColor(.secondary)
        }
    }

    var comparisonRow: some View {
        HStack(spacing: Constants.comparisonSpacing) {
            comparisonBadge
            VStack(alignment: .leading, spacing: Constants.comparisonTextSpacing) {
                Text(comparisonHeadline)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(Color(UIColor.label))
                Text("\(Strings.yourAverage)  \(MetricFormatter.text(for: average, isRate: isRate))")
                    .font(.caption)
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

    var comparisonHeadline: String {
        switch comparison.direction {
        case .above: return "\(comparison.magnitudePercent)% \(Strings.aboveAverage)"
        case .below: return "\(comparison.magnitudePercent)% \(Strings.belowAverage)"
        case .inLine: return Strings.inLineWithAverage
        }
    }

    var comparisonSymbolName: String {
        switch comparison.direction {
        case .above: return "arrow.up"
        case .below: return "arrow.down"
        case .inLine: return "equal"
        }
    }

    var comparisonColor: Color {
        switch comparison.direction {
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
            value: 468,
            average: 498,
            maxValue: 702,
            metricTitle: "Engagement",
            isRate: false,
            comparison: GaugeComparison(value: 468, average: 498))
    }
}
