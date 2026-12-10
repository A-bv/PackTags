import SwiftUI
import NeumorphicSwiftUI

struct HeroGaugeView: View {
    let fillFraction: Double
    let averageFraction: Double
    let valueText: String
    let title: String
    let changeText: String
    let comparisonText: String
    let averageMarkText: String
    let averageText: String
    let direction: GaugeComparisonDirection

    private enum Constants {
        static let diameter: CGFloat = 160
        static let ringLineWidth: CGFloat = 10
        static let ringInsetFromWellEdge: CGFloat = 12
        static let ringStartRotationDegrees: Double = -90
        static let fullTurnDegrees: Double = 360
        static let ringRadius = diameter / 2 - ringInsetFromWellEdge
        static let ringOuterRadius = ringRadius + ringLineWidth / 2
        static let averageCutWidth: CGFloat = 3
        static let averageCutLength: CGFloat = ringLineWidth + 2
        static let averageMarkGap: CGFloat = 8
        static let valueToLabelSpacing: CGFloat = 2
        static let smallestTitleScale: CGFloat = 0.6
        static let titleInsetFromRing: CGFloat = 8
        static let widthInsideRing = diameter - 2 * (ringInsetFromWellEdge + ringLineWidth + titleInsetFromRing)
        static let changeSymbolSpacing: CGFloat = 2
        static let gradientStart = Color.brandAccentLight
        static let gradientEnd = Color.brandAccentDeep
        static let trackColor = Color.brandAccent.opacity(0.12)
    }

    @State private var averageMarkSize = CGSize.zero

    var body: some View {
        ring
            .overlay { averageMark }
            .padding(averageMarkOffset.height < 0 ? .top : .bottom, averageMarkOverflow)
            .accessibilityElement(children: .combine)
    }
}

private extension HeroGaugeView {
    var ring: some View {
        ZStack {
            Color.clear
                .neumorphicInnerShadow(in: Circle())
            ringCutAtTheAverage
            centerContent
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

    var averageMark: some View {
        Text(averageMarkText)
            .font(.footnote)
            .foregroundColor(.secondary)
            .fixedSize()
            .onGeometryChange(for: CGSize.self) { $0.size } action: { averageMarkSize = $0 }
            .offset(averageMarkOffset)
            .accessibilityLabel(averageText)
    }

    var averageMarkOffset: CGSize {
        let angle = 2 * Double.pi * averageFraction
        let horizontal = sin(angle)
        let vertical = -cos(angle)
        let distance = Constants.ringOuterRadius + Constants.averageMarkGap
            + abs(horizontal) * averageMarkSize.width / 2
            + abs(vertical) * averageMarkSize.height / 2
        return CGSize(width: horizontal * distance, height: vertical * distance)
    }

    var averageMarkOverflow: CGFloat {
        max(0, abs(averageMarkOffset.height) + averageMarkSize.height / 2 - Constants.diameter / 2)
    }

    var centerContent: some View {
        VStack(spacing: Constants.valueToLabelSpacing) {
            Text(valueText)
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(Color(UIColor.label))
                .lineLimit(1)
                .minimumScaleFactor(Constants.smallestTitleScale)
            Text(title)
                .font(.footnote)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(Constants.smallestTitleScale)
            changeLabel
        }
        .frame(maxWidth: Constants.widthInsideRing)
    }

    var changeLabel: some View {
        HStack(spacing: Constants.changeSymbolSpacing) {
            Image(systemName: changeSymbolName)
            Text(changeText)
        }
        .font(.footnote.weight(.bold))
        .foregroundColor(changeColor)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(comparisonText)
    }

    var changeSymbolName: String {
        switch direction {
        case .above: return "arrow.up"
        case .below: return "arrow.down"
        case .inLine: return "equal"
        }
    }

    var changeColor: Color {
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
            changeText: "6%",
            comparisonText: "6% below your average",
            averageMarkText: "avg 498",
            averageText: "your average  498",
            direction: .below)
    }
}
