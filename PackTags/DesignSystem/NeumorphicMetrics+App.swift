import NeumorphicSwiftUI

extension NeumorphicMetrics {
    static var circleButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 6, strokeWidth: 2, depth: 5)
    }

    static var roundActionButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 28, shadowRadius: 6, strokeWidth: 2, depth: 5)
    }

    static var trayBump: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 22, shadowRadius: 3, strokeWidth: 0, depth: 2)
    }

    static var smallRoundButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 3, strokeWidth: 0, depth: 3)
    }
}
