import Foundation
import ConnectedInsights

enum ProfileDataTransformer {
    private enum InsightName {
        static let reach = "reach"
        static let views = "views"
        static let totalInteractions = "total_interactions"
    }

    private struct Insights {
        let reach: CGFloat?
        let views: CGFloat?
        let interactions: CGFloat?
    }

    static func transform(
        response: Profile,
        metric: AnalyticsMetric = .engagement,
        rawInsights: Bool = true
    ) -> TransformedProfileModel? {
        guard let media = response.media?.data else {
            AppLogger.insights.info("Profile has no media to transform.")
            return nil
        }

        return TransformedProfileModel(
            username: response.username,
            followersCount: response.followersCount,
            posts: media.compactMap { post in
                guard let insights = insights(of: post) else { return nil }
                return TransformedProfileModel.MeasuredPost(
                    likes: likes(of: post),
                    comments: comments(of: post),
                    rate: rawInsights
                        ? value(of: metric, in: insights)
                        : rate(of: metric, in: insights, followersCount: response.followersCount))
            })
    }
}

// MARK: - One post

extension ProfileDataTransformer {
    private static func likes(of post: InstagramPost) -> Int {
        post.likeCount ?? 0
    }

    private static func comments(of post: InstagramPost) -> Int {
        post.commentsCount ?? 0
    }

    private static func insights(of post: InstagramPost) -> Insights? {
        guard let reach = insight(named: InsightName.reach, of: post),
              let views = insight(named: InsightName.views, of: post),
              let interactions = insight(named: InsightName.totalInteractions, of: post) else {
            AppLogger.insights.debug("Media item missing reach/views/total_interactions insights.")
            return nil
        }
        let hasReactions = likes(of: post) > 0 || comments(of: post) > 0 || interactions > 0
        return Insights(
            reach: knownFigure(reach, hasReactions: hasReactions),
            views: knownFigure(views, hasReactions: hasReactions),
            interactions: knownFigure(interactions, hasReactions: hasReactions))
    }

    private static func knownFigure(_ figure: CGFloat, hasReactions: Bool) -> CGFloat? {
        figure == 0 && hasReactions ? nil : figure
    }

    private static func insight(named name: String, of post: InstagramPost) -> CGFloat? {
        post.insights?.data.first { $0.name == name }.map { CGFloat($0.values.first?.value ?? 0) }
    }
}

// MARK: - Figures

extension ProfileDataTransformer {
    private static func value(of metric: AnalyticsMetric, in insights: Insights) -> CGFloat? {
        switch metric {
        case .engagement: return insights.interactions
        case .reach: return insights.reach
        case .views: return insights.views
        }
    }

    private static func rate(of metric: AnalyticsMetric, in insights: Insights, followersCount: Int?) -> CGFloat? {
        switch metric {
        case .engagement: return percentageOrZero(insights.interactions, of: CGFloat(followersCount ?? 0))
        case .reach: return percentageOrZero(insights.interactions, of: insights.reach)
        case .views: return percentageOrZero(insights.interactions, of: insights.views)
        }
    }

    private static func percentageOrZero(_ part: CGFloat?, of whole: CGFloat?) -> CGFloat? {
        guard let part, let whole else { return nil }
        return whole == 0 ? 0 : part * 100 / whole
    }
}
