import NeumorphicSwiftUI

extension NeumorphicMetrics {
    static var wideButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 6, strokeWidth: 1.5, depth: 5)
    }

    static var chip: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 14, shadowRadius: 4, strokeWidth: 1.5, depth: 3)
    }

    static var circleButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 6, strokeWidth: 2, depth: 5)
    }
}
