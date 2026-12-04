import SwiftUI
import NeumorphicSwiftUI

extension NeumorphicPalette {
    static var app: NeumorphicPalette {
        NeumorphicPalette(
            gradientStart: .mphStart,
            gradientEnd: .mphEnd,
            lowerShadow: .lowerShadow,
            upperShadow: .upperShadow,
            highlightStroke: .brandAccent,
            baseStroke: .brandAccentDeep,
            background: .bgFillColor)
    }
}
