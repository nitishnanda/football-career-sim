import Foundation

struct TeamData: Decodable, Sendable {
    // Everybody in the first team has the id that opens his page. Without one it is the player himself, or one of the U18s, who have no page. clubNo and oppNo open the page of a club.
    struct Contender: Decodable, Sendable { var id: Int?; var name: String; var full: String; var me: Bool; var ovr: Int; var avg: Double?; var goals: Int; var starts: Int }
    /// The player and the man in his place, whoever starts first.
    struct Spot: Decodable, Sendable { var verb: String; var men: [Contender] }
    /// A place in the line-up. line is his row on the pitch, 0 for the attack; job is his position in full, for VoiceOver.
    struct Man: Decodable, Sendable { var id: Int?; var name: String; var short: String; var pos: String; var job: String; var line: Int; var ovr: Int; var me: Bool }
    /// did is what one of the U18s has done this season, such as "5 games · 2 goals · 6.91".
    struct Member: Decodable, Sendable { var id: Int?; var name: String; var pos: String; var job: String; var age: Int; var ovr: Int; var did: String?; var me: Bool }
    struct Stat: Decodable, Sendable { var label: String; var value: String }
    struct Leader: Decodable, Sendable { var id: Int?; var name: String; var value: Int; var me: Bool }
    /// A match of the club's. Without goals it has not been played yet.
    struct Match: Decodable, Sendable { var opp: String; var oppNo: Int?; var home: Bool; var neutral: Bool; var note: String; var gf: Int?; var ga: Int?; var result: String? }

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
