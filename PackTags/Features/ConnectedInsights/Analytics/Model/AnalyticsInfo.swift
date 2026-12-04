import Foundation

struct AnalyticsInfo: Identifiable, Equatable {
    let id: String
    let title: String
    let formulaParts: [FormulaPart]
    let message: String
}
