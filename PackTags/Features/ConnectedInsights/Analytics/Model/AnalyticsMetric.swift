import Foundation

enum AnalyticsMetric: Int, CaseIterable {
    case engagement
    case reach
    case views

    func next() -> AnalyticsMetric {
        AnalyticsMetric(rawValue: rawValue + 1) ?? .engagement
    }
}
