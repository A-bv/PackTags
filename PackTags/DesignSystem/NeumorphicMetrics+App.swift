import NeumorphicSwiftUI

extension NeumorphicMetrics {
    static var wideButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 8, strokeWidth: 3, depth: 6)
    }

    static var chip: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 14, shadowRadius: 5, strokeWidth: 2, depth: 4)
    }

    static var circleButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 6, strokeWidth: 2, depth: 5)
    }
}
