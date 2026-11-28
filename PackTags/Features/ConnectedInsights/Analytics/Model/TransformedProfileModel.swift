import Foundation

struct TransformedProfileModel {
    let username: String?
    let followersCount: Int?
    let postsCount: Int?

    let totalLikes: Int?
    let totalComments: Int?
    let averageLikes: Double?
    let averageComments: Double?
    let likesPerPost: [Int]
    let commentsPerPost: [Int]
    let rates: [CGFloat?]
    let postTimes: [Double?]
    let averageRate: CGFloat?
    let maxRate: CGFloat?
    let captions: [String?]

    init(
        username: String? = nil,
        followersCount: Int? = nil,
        totalLikes: Int? = nil,
        totalComments: Int? = nil,
        averageLikes: Double? = nil,
        averageComments: Double? = nil,
        likesPerPost: [Int] = [],
        commentsPerPost: [Int] = [],
        rates: [CGFloat?] = [nil],
        postTimes: [CDouble?] = [nil],
        averageRate: CGFloat? = nil,
        maxRate: CGFloat? = nil,
        captions: [String?] = [nil]
    ) {
        self.username = username
        self.followersCount = followersCount
        self.totalLikes = totalLikes
        self.totalComments = totalComments
        self.averageLikes = averageLikes
        self.averageComments = averageComments
        self.likesPerPost = likesPerPost
        self.commentsPerPost = commentsPerPost
        self.rates = rates
        self.postTimes = postTimes
        self.averageRate = averageRate
        self.maxRate = maxRate
        self.captions = captions
        self.postsCount = rates.count
    }
}
