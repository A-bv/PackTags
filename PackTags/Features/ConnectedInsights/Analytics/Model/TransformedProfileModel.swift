import Foundation

struct TransformedProfileModel {
    struct MeasuredPost {
        let likes: Int
        let comments: Int
        let rate: CGFloat?
    }

    let username: String?
    let followersCount: Int?
    let posts: [MeasuredPost]

    var averageLikes: Double {
        average(of: posts.map { Double($0.likes) })
    }

    var averageComments: Double {
        average(of: posts.map { Double($0.comments) })
    }

    var averageRate: CGFloat {
        average(of: knownRates)
    }

    var maxRate: CGFloat {
        knownRates.max() ?? 0
    }

    var knownRates: [CGFloat] {
        posts.compactMap(\.rate)
    }

    private func average<Value: BinaryFloatingPoint>(of values: [Value]) -> Value {
        values.isEmpty ? 0 : values.reduce(0, +) / Value(values.count)
    }
}
