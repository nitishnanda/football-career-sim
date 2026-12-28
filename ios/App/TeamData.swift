import Foundation

struct TeamData: Decodable, Sendable {
    // Everybody in the first team has the id that opens his page. Without one it is the player himself, or one of the U18s, who have no page. clubNo and oppNo open the page of a club.
    struct Contender: Decodable, Sendable { var id: Int?; var name: String; var full: String; var me: Bool }
    /// One thing the two are compared on. best is the side with the better number, nil when they are level.
    struct Measure: Decodable, Sendable { var label: String; var values: [String]; var best: Int? }
    /// The player and the man in his place, whoever starts first.
    struct Spot: Decodable, Sendable { var verb: String; var men: [Contender]; var rows: [Measure] }
    /// The chance that he starts the next match, in percent. With his country the opponent is not known, and has no number.
    struct Start: Decodable, Sendable { var pct: Int; var opp: String; var oppId: Int?; var oppNo: Int?; var place: String; var comp: String?; var reason: String?; var status: String }
    struct Trust: Decodable, Sendable { var value: Int; var word: String }
    /// What the board wants, and where the club is against it. ok is nil before the first match.
    struct Target: Decodable, Sendable { var goal: String; var ok: Bool?; var now: String }
    /// A place in the line-up. line is his row on the pitch, 0 for the attack; job is his position in full, for VoiceOver.
    struct Man: Decodable, Sendable { var id: Int?; var name: String; var short: String; var pos: String; var job: String; var line: Int; var ovr: Int; var me: Bool }
    /// did is what one of the U18s has done this season, such as "5 games · 2 goals · 6.91".
    struct Member: Decodable, Sendable { var id: Int?; var name: String; var pos: String; var job: String; var age: Int; var ovr: Int; var did: String?; var me: Bool }
    struct Stat: Decodable, Sendable { var label: String; var value: String }
    struct Leader: Decodable, Sendable { var id: Int?; var name: String; var value: Int; var me: Bool }
    /// A match of the club's. Without goals it has not been played yet.
    struct Match: Decodable, Sendable { var opp: String; var oppNo: Int?; var home: Bool; var neutral: Bool; var note: String; var gf: Int?; var ga: Int?; var result: String? }

    /// What to say instead of all the rest when he has no club.
    var empty: String?
    var start: Start?
    /// Why there is no chance to give, such as the end of the season.
    var idle: String?
    var trust: Trust?
    var target: Target?
    /// Whether this is the U18 team, and whether he plays there and can look at both teams.
    var youth: Bool
    var inYouth: Bool
    var club: String
    var clubNo: Int?
    var clubId: Int?
    var summary: String?
    var manager: String?
    var board: String?
    var ground: String?
    var spot: Spot?
    var formation: String?
    var xi: [Man]
    var squad: [Member]
    var stats: [Stat]
    var scorers: [Leader]
    var assists: [Leader]
    var fixtures: [Match]

    var comingUp: [Match] { fixtures.filter { $0.gf == nil } }
    var results: [Match] { fixtures.filter { $0.gf != nil }.reversed() }
}
