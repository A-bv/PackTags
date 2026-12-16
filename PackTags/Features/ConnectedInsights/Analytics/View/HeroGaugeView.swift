import SwiftUI
import NeumorphicSwiftUI

struct HeroGaugeView: View {
    let fillFraction: Double
    let averageFraction: Double
    let valueText: String
    let title: String
    let changeText: String
    let averageMarkText: String
    let spokenSummary: String
    let direction: GaugeComparisonDirection
    var keepClear: CGRect = .null
    var availableHalfWidth: CGFloat = 0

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
            .padding(.vertical, spaceKeptForTheAverageMark)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenSummary)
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
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .fixedSize()
            .onGeometryChange(for: CGSize.self) { $0.size } action: { averageMarkSize = $0 }
            .offset(averageMarkOffset)
    }

    var averageMarkPlacement: AverageMarkPlacement {
        AverageMarkPlacement(
            fraction: averageFraction,
            labelSize: averageMarkSize,
            distanceFromCenter: Constants.ringOuterRadius + Constants.averageMarkGap,
            gap: Constants.averageMarkGap,
            keepClear: keepClear,
            availableHalfWidth: availableHalfWidth)
    }

    var averageMarkOffset: CGSize {
        averageMarkPlacement.offset
    }

    var spaceKeptForTheAverageMark: CGFloat {
        max(0, averageMarkPlacement.farthestVerticalReach - Constants.diameter / 2)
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

struct AverageMarkPlacement {
    let fraction: Double
    let labelSize: CGSize
    let distanceFromCenter: CGFloat
    let gap: CGFloat
    let keepClear: CGRect
    var availableHalfWidth: CGFloat = 0

    var offset: CGSize {
        let radial = CGSize(width: widthKeptOnScreen(radialOffset.width), height: radialOffset.height)
        guard labelFrame(at: radial).intersects(keepClear.insetBy(dx: -gap, dy: -gap)) else { return radial }
        return CGSize(width: radial.width, height: heightBeside(keepClear, from: radial.height))
    }

    var farthestVerticalReach: CGFloat {
        let reachAroundTheRing = distanceFromCenter + labelSize.height
        guard !keepClear.isNull else { return reachAroundTheRing }
        let reachBesideKeepClear = max(-keepClear.minY, keepClear.maxY) + gap + labelSize.height
        return max(reachAroundTheRing, reachBesideKeepClear)
    }
}

private extension AverageMarkPlacement {
    var radialOffset: CGSize {
        let angle = 2 * Double.pi * fraction
        let horizontal = sin(angle)
        let vertical = -cos(angle)
        let distance = distanceFromCenter
            + abs(horizontal) * labelSize.width / 2
            + abs(vertical) * labelSize.height / 2
        return CGSize(width: horizontal * distance, height: vertical * distance)
    }

    func widthKeptOnScreen(_ width: CGFloat) -> CGFloat {
        guard availableHalfWidth > 0 else { return width }
        let farthest = max(0, availableHalfWidth - labelSize.width / 2)
        return min(max(width, -farthest), farthest)
    }

    func labelFrame(at offset: CGSize) -> CGRect {
        CGRect(
            x: offset.width - labelSize.width / 2,
            y: offset.height - labelSize.height / 2,
            width: labelSize.width,
            height: labelSize.height)
    }

    func heightBeside(_ zone: CGRect, from height: CGFloat) -> CGFloat {
        height <= zone.midY
            ? zone.minY - gap - labelSize.height / 2
            : zone.maxY + gap + labelSize.height / 2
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
            averageMarkText: "avg 498",
            spokenSummary: "Metric: Engagement. Selected post: Latest post. Value for Engagement: 468, 6% below your average",
            direction: .below)
    }
}
