import Foundation

struct TeamData: Decodable, Sendable {
    struct Contender: Decodable, Sendable { var name: String; var me: Bool; var ovr: Int; var avg: Double?; var goals: Int; var starts: Int }
    /// The player and the man in his place, whoever starts first.
    struct Spot: Decodable, Sendable { var verb: String; var men: [Contender] }
    /// A place in the line-up. line is his row on the pitch, 0 for the attack; job is his position in full, for VoiceOver.
    struct Man: Decodable, Sendable { var name: String; var short: String; var pos: String; var job: String; var line: Int; var ovr: Int; var me: Bool }
    struct Member: Decodable, Sendable { var name: String; var pos: String; var job: String; var age: Int; var ovr: Int; var me: Bool }
    struct Stat: Decodable, Sendable { var label: String; var value: String }
    struct Leader: Decodable, Sendable { var name: String; var value: Int; var me: Bool }
    /// A match of the club's. Without goals it has not been played yet.
    struct Match: Decodable, Sendable { var opp: String; var oppId: Int?; var home: Bool; var note: String; var gf: Int?; var ga: Int?; var result: String? }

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
