import SwiftUI
import NeumorphicSwiftUI

struct RaisedCircle: View {
    @Environment(\.neumorphicPalette) private var palette
    @Environment(\.neumorphicMetrics) private var metrics

    var body: some View {
        surface
            .background(surface.shadow(
                color: palette.upperShadow, radius: metrics.shadowRadius, x: -metrics.depth, y: -metrics.depth))
            .background(surface.shadow(
                color: palette.lowerShadow, radius: metrics.shadowRadius, x: metrics.depth, y: metrics.depth))
    }

    private var surface: some View {
        Circle().fill(LinearGradient(palette.gradientStart, palette.gradientEnd))
    }
}

#Preview {
    RaisedCircle()
        .frame(width: 44, height: 44)
        .neumorphicMetrics(.circleButton)
        .padding()
        .background(Color.bgFillColor)
        .packTagsStyle()
}
