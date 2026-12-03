import NeumorphicSwiftUI

extension NeumorphicMetrics {
    static var raisedBar: NeumorphicMetrics {
        NeumorphicMetrics(shadowRadius: 3, depth: 3)
    }

    static var circleButton: NeumorphicMetrics {
        NeumorphicMetrics(cornerRadius: 20, shadowRadius: 6, strokeWidth: 2, depth: 5)
    }
}
