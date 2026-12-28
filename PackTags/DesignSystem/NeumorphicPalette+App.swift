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

    static var overAPhoto: NeumorphicPalette {
        NeumorphicPalette(
            gradientStart: .mphStart,
            gradientEnd: .mphEnd,
            lowerShadow: .black.opacity(0.3),
            upperShadow: .clear,
            highlightStroke: .brandAccent,
            baseStroke: .brandAccentDeep,
            background: .bgFillColor)
    }

    static var aurora: NeumorphicPalette {
        NeumorphicPalette(
            gradientStart: .auroraBlue,
            gradientEnd: .auroraViolet,
            lowerShadow: .lowerShadow,
            upperShadow: .upperShadow,
            highlightStroke: .brandAccent,
            baseStroke: .brandAccentDeep)
    }
}
