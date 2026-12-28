import Foundation

/// Whatever is waiting for a choice: an academy, what to train, or the end of the season with its offers.
struct PendingData: Decodable, Sendable {
    struct Option: Decodable, Sendable {
        // every kind
        var title: String; var text: String
        var index: Int?
        // training
        var key: String?; var group: String?; var value: Int?
        // academies and offers
        var kind: String?; var club: String?; var clubId: Int?; var league: String?
        /// What is behind an offer: the wage against his own, his place among what the club pays, the bids and the money.
        var more: [Fact]?
        // which buttons an offer has
        var canAccept: Bool?; var canReject: Bool?; var canCounter: Bool?; var canPush: Bool?; var canAsk: Bool?
    }
    struct Stat: Decodable, Sendable { var label: String; var value: String }
    struct Champion: Decodable, Sendable { var name: String; var club: String }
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
    var decisionsLeft: Int?; var canAdvise: Bool?; var agent: String?; var reinvention: Reinvention?
}
