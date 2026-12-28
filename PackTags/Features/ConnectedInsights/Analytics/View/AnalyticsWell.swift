import SwiftUI
import NeumorphicSwiftUI

enum AnalyticsWell {
    static let cornerRadius = ScreenLayout.cornerRadius
    static let horizontalPadding: CGFloat = 16
    static let verticalPadding: CGFloat = 14
}

extension View {
    func analyticsWell() -> some View {
        self
            .padding(.horizontal, AnalyticsWell.horizontalPadding)
            .padding(.vertical, AnalyticsWell.verticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: AnalyticsWell.cornerRadius))
            .neumorphicMetrics(.well)
    }
}
