struct AnalyticsOverviewModel: Identifiable {
    var id: Int
    var title: String
    var value: String
    var systemImageName: String
}

/// Display-ready overview cell, with the label and subtitle already resolved
/// by the view model (single-post vs. multi-post), so the grid only renders.
struct AnalyticsOverviewItem: Identifiable {
    let id: Int
    let label: String
    let value: String
    let subtitle: String
    let systemImageName: String
}
