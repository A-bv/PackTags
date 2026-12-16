struct AnalyticsOverviewModel: Identifiable {
    var id: Int
    var title: String
    var value: String
    var systemImageName: String
}

struct AnalyticsOverviewItem: Identifiable {
    let id: Int
    let label: String
    let value: String
    let subtitle: String
    let systemImageName: String
    let spokenLabel: String
}
