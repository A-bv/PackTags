import Foundation

enum AnalyticsSymbols {
    static let engagement = "suit.heart.fill"
    static let likes = "heart"
    static let comments = "bubble"
    static let saves = "bookmark"
    static let shares = "paperplane"
    static let reach = "person.2"
    static let views = "eye"
}

struct AnalyticsMetricWording {
    private enum Strings {
        static let likesWord = "likes".localized()
        static let commentsWord = "comments".localized()
        static let savesWord = "saves".localized()
        static let sharesWord = "shares".localized()
        static let spokenLikesWord = "likes, spoken".localized()
        static let engagement = "Engagement".localized()
        static let reach = "Reach".localized()
        static let views = "Views".localized()
        static let eR = "Engagement rate".localized()
        static let eRR = "Engagement rate by reach".localized()
        static let eRV = "Engagement rate by views".localized()
        static let engagementRateFormula = "Engagement ÷ followers × 100".localized()
        static let reachRateFormula = "Engagement ÷ reach × 100".localized()
        static let viewsRateFormula = "Engagement ÷ views × 100".localized()
        static let reachFormula = "Accounts that saw the post".localized()
        static let viewsFormula = "Times the post was shown".localized()
        static let engagementDefinition = "Spot the posts that get the most reactions.".localized()
        static let reachDefinition = "See how far your post goes, followers or not.".localized()
        static let viewsDefinition = "More views than reach: people come back to it.".localized()
        static let eRDefinition = "The engagement rate tells if your followers react.".localized()
        static let eRRDefinition = "The engagement rate by reach tells if the post is liked.".localized()
        static let eRVDefinition = "The engagement rate by views tells if views get reactions.".localized()
    }

    let metric: AnalyticsMetric
    let showsValues: Bool

    static func label(of metric: AnalyticsMetric) -> String {
        AnalyticsMetricWording(metric: metric, showsValues: true).title
    }

    static func symbolName(of metric: AnalyticsMetric) -> String {
        switch metric {
        case .engagement: return AnalyticsSymbols.engagement
        case .reach: return AnalyticsSymbols.reach
        case .views: return AnalyticsSymbols.views
        }
    }

    var info: AnalyticsInfo {
        AnalyticsInfo(id: "\(metric)-\(showsValues)", title: title, formulaParts: formulaParts, message: message)
    }

    var title: String {
        switch metric {
        case .engagement: return showsValues ? Strings.engagement : Strings.eR
        case .reach: return showsValues ? Strings.reach : Strings.eRR
        case .views: return showsValues ? Strings.views : Strings.eRV
        }
    }

    var message: String {
        switch metric {
        case .engagement: return showsValues ? Strings.engagementDefinition : Strings.eRDefinition
        case .reach: return showsValues ? Strings.reachDefinition : Strings.eRRDefinition
        case .views: return showsValues ? Strings.viewsDefinition : Strings.eRVDefinition
        }
    }

    var spokenFormula: String {
        guard addsUpReactions else { return formula }
        return [Strings.spokenLikesWord, Strings.commentsWord, Strings.savesWord, Strings.sharesWord]
            .joined(separator: " + ")
    }

    private var addsUpReactions: Bool {
        metric == .engagement && showsValues
    }

    private var formulaParts: [FormulaPart] {
        guard addsUpReactions else { return FormulaPart.parts(of: formula) }
        return FormulaPart.icons(adding: [
            (Strings.likesWord, AnalyticsSymbols.likes),
            (Strings.commentsWord, AnalyticsSymbols.comments),
            (Strings.savesWord, AnalyticsSymbols.saves),
            (Strings.sharesWord, AnalyticsSymbols.shares)])
    }

    private var formula: String {
        switch metric {
        case .engagement: return Strings.engagementRateFormula
        case .reach: return showsValues ? Strings.reachFormula : Strings.reachRateFormula
        case .views: return showsValues ? Strings.viewsFormula : Strings.viewsRateFormula
        }
    }
}
