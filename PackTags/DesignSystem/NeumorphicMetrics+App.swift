import NeumorphicSwiftUI

extension NeumorphicMetrics {
    static var circleButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 22, shadowRadius: 6, strokeWidth: 0, depth: 5, lightShadowReach: 1)
    }

    static var roundActionButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 28, shadowRadius: 6, strokeWidth: 0, depth: 5)
    }

    static var well: NeumorphicMetrics {
        NeumorphicMetrics(shadowRadius: 5, depth: 6)
    }

    static var gauge: NeumorphicMetrics {
        NeumorphicMetrics(shadowRadius: 8, depth: 7, lightShadowReach: 1)
    }

    static var themeCard: NeumorphicMetrics {
        NeumorphicMetrics(shadowRadius: 6, depth: 6)
    }

    static var trayBump: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 22, shadowRadius: 3, strokeWidth: 0, depth: 2)
    }

    static var smallRoundButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 3, strokeWidth: 0, depth: 3)
    }
}
