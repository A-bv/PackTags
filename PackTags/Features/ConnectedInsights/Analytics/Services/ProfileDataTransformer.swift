import Foundation
import ConnectedInsights

enum ProfileDataTransformer {
    private enum InsightName {
        static let reach = "reach"
        static let views = "views"
        static let totalInteractions = "total_interactions"
    }

    static func transform(
        response: Profile,
        metric: AnalyticsMetric = .engagement,
        rawInsights: Bool = true
    ) -> TransformedProfileModel? {
        guard let metrics = computeMetrics(profileResponse: response, rawInsights: rawInsights) else { return nil }

        let averageLikes = averageInt(metrics.likeArray)
        let averageComments = averageInt(metrics.commentArray)

        let engagementRates = [
            metrics.engagementRateFollowers,
            metrics.engagementRateReach,
            metrics.engagementRateViews]

        var averageRate = [CGFloat?]()
        var maxRate = [CGFloat?]()

        for rates in engagementRates {
            averageRate.append(averageCGFloat(rates))
            maxRate.append(rates.max() ?? 0)
        }

        let rateArrayIndexForMetric = metric.rawValue

        return TransformedProfileModel(
            username: response.username,
            followersCount: response.followersCount,
            totalLikes: metrics.likeArray.reduce(0, +),
            totalComments: metrics.commentArray.reduce(0, +),
            averageLikes: averageLikes,
            averageComments: averageComments,
            likesPerPost: metrics.likeArray,
            commentsPerPost: metrics.commentArray,
            rates: engagementRates[rateArrayIndexForMetric],
            postTimes: metrics.times,
            averageRate: averageRate[rateArrayIndexForMetric],
            maxRate: maxRate[rateArrayIndexForMetric],
            captions: metrics.captions)
    }

    private static func averageInt(_ array: [Int]) -> Double {
        guard !array.isEmpty else { return 0 }
        return Double(array.reduce(0, +)) / Double(array.count)
    }

    private static func averageCGFloat(_ array: [CGFloat]) -> CGFloat {
        guard !array.isEmpty else { return 0 }
        return array.reduce(0, +) / CGFloat(array.count)
    }
}

extension ProfileDataTransformer {
    private static func computeMetrics(profileResponse: Profile, rawInsights: Bool) -> SubTransformedProfileModel? {
        var likeArray = [Int]()
        var commentArray = [Int]()
        var sumLikesCommentsArray = [CGFloat]()
        var viewsArray = [CGFloat]()
        var reachArray = [CGFloat]()
        var times = [Double?]()
        var captions = [String?]()

        guard let numberOfMedias = profileResponse.media?.data.count else {
            AppLogger.insights.info("Profile has no media to transform.")
            return nil
        }

        for i in 0..<numberOfMedias {
            let mediaData = profileResponse.media?.data[i]

            likeArray.append(mediaData?.likeCount ?? 0)
            commentArray.append(mediaData?.commentsCount ?? 0)
            captions.append(mediaData?.caption ?? "")

            let insights = mediaData?.insights?.data ?? []
            func insightValue(named name: String) -> CGFloat? {
                insights.first { $0.name == name }.map { CGFloat($0.values.first?.value ?? 0) }
            }

            if let reach = insightValue(named: InsightName.reach),
               let views = insightValue(named: InsightName.views),
               let interactions = insightValue(named: InsightName.totalInteractions) {
                reachArray.append(reach)
                viewsArray.append(views)
                sumLikesCommentsArray.append(interactions)
            } else {
                AppLogger.insights.debug("Media item missing reach/views/total_interactions insights.")
            }

            times.append(mediaData?.timestamp?.timeIntervalSince1970)
        }

        let engagementRateFollowers = getEngagementByFollowerRates(
            engagementArray: sumLikesCommentsArray, followersCount: profileResponse.followersCount)
        let engagementRateViews = percentagesOrZero(of: sumLikesCommentsArray, per: viewsArray)
        let engagementRateReach = percentagesOrZero(of: sumLikesCommentsArray, per: reachArray)

        return SubTransformedProfileModel(
            likeArray: likeArray,
            commentArray: commentArray,
            engagementRateFollowers: rawInsights ? sumLikesCommentsArray : engagementRateFollowers,
            times: times,
            captions: captions,
            engagementRateViews: rawInsights ? viewsArray : engagementRateViews,
            engagementRateReach: rawInsights ? reachArray : engagementRateReach)
    }

    private static func getEngagementByFollowerRates(engagementArray: [CGFloat], followersCount: Int?) -> [CGFloat] {
        guard let followersCount, followersCount != 0 else {
            return engagementArray.map { _ in 0 }
        }
        return engagementArray.map { $0 * 100.0 / CGFloat(followersCount) }
    }

    private static func percentagesOrZero(of engagement: [CGFloat], per denominators: [CGFloat]) -> [CGFloat] {
        denominators.indices.map {
            denominators[$0] == 0 ? 0 : engagement[$0] * 100 / denominators[$0]
        }
    }
}
