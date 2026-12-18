import SwiftUI
import NeumorphicSwiftUI

enum AnalyticsWell {
    static let cornerRadius: CGFloat = 16
    static let horizontalPadding: CGFloat = 12
    static let verticalPadding: CGFloat = 10
}

extension View {
    func analyticsWell() -> some View {
        self
            .padding(.horizontal, AnalyticsWell.horizontalPadding)
            .padding(.vertical, AnalyticsWell.verticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .neumorphicInnerShadow(in: RoundedRectangle(cornerRadius: AnalyticsWell.cornerRadius))
    }
}
