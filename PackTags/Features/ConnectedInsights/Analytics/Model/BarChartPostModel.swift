import SwiftUI

struct BarChartPostModel: Identifiable {
    var id: Int
    var post: String
    var rate: CGFloat
    var rateText: String
    var barHeight: CGFloat
}

extension BarChartPostModel {
    static let maxBarHeight: CGFloat = 40
    static let baselineBarHeight: CGFloat = 5

    static func barHeight(rate: CGFloat, maxRate: CGFloat) -> CGFloat {
        let safeMaxRate = maxRate == 0 ? 1 : maxRate
        return (rate / safeMaxRate) * maxBarHeight + baselineBarHeight
    }
}
