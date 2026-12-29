import Foundation

/// Whatever is waiting for a choice: an academy, what to train, or the end of the season with its offers.
struct PendingData: Decodable, Sendable {
    struct Option: Decodable, Sendable {
        var stance: String?, blocked: String?
        // every kind
        var title: String; var text: String
        var index: Int?
        // training
        var key: String?; var group: String?; var value: Int?
        // academies and offers
        var kind: String?; var club: String?; var clubId: Int?; var league: String?
        /// What is behind an offer: the wage against his own, his place among what the club pays, the bids and the money.
        var more: [Fact]?
        var wage: Double?; var years: Int?; var role: String?; var fee: String?
        // which buttons an offer has
        var canAccept: Bool?; var canReject: Bool?; var canCounter: Bool?; var canPush: Bool?; var canAsk: Bool?
    }
    struct Stat: Decodable, Sendable { var label: String; var value: String }
    struct Champion: Decodable, Sendable { var name: String; var club: String; var clubId: Int? }
    /// The season that just ended.
    struct Recap: Decodable, Sendable {
        /// change is against the season before, and up says whether that is more. rating is set for the average rating only.
        struct Tile: Decodable, Sendable { var label: String; var value: String; var change: String?; var up: Bool?; var rating: Double? }
        struct Young: Decodable, Sendable { var name: String; var winner: String; var club: String; var clubId: Int?; var mine: String? }
        struct Scorer: Decodable, Sendable { var league: String; var name: String; var goals: Int; var mine: String? }
        var headline: String; var tiles: [Tile]; var standing: [Stat]; var milestones: [String]; var young: [Young]; var scorers: [Scorer]; var vote: String
    }
    struct Voted: Decodable, Sendable { var name: String; var club: String; var me: Bool }
    struct Reinvention: Decodable, Sendable { var title: String; var text: String; var options: [Option] }

    var type: String
    var title: String
    var text: String
    var options: [Option]
    var selected: Int?       // the academy picked so far
    var focus: String?       // what he trains
    var stats: [Stat]?       // the end of the season
    // the end of the season
    var honours: [String]?; var awards: [String]?; var champions: [Champion]?; var ballonDorName: String?; var ballonDor: [Voted]?
    var recap: Recap?
    var decisionsLeft: Int?; var canAdvise: Bool?; var agent: String?; var reinvention: Reinvention?
}
