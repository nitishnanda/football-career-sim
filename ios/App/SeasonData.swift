import Foundation

struct SeasonData: Decodable, Sendable {
    struct Player: Decodable, Sendable { var name: String; var club: String; var pos: String; var age: Int; var ovr: Int; var role: String
        /// How much his overall has changed since the season began. Nil outside a season.
        var gain: Int?
    }
    /// After a block of matches, until the next one.
    struct CheckIn: Decodable, Sendable { var text: String }
    /// His first place in the first team, until he has seen it.
    struct Promotion: Decodable, Sendable {
        struct Rival: Decodable, Sendable { var name: String; var ovr: Int }
        struct Youth: Decodable, Sendable { var apps: Int; var goals: Int; var assists: Int }
        var club: String; var clubId: Int?; var age: Int; var role: String; var ahead: [Rival]; var first: Fixture?; var u18: Youth
    }
    /// What the whole career was worth, once he has retired.
    struct Legacy: Decodable, Sendable { var tier: String; var score: Int; var stats: [Fact]; var facts: [Fact]; var trophies: [CareerData.Trophy] }
    struct Scorer: Decodable, Sendable { var home: Bool; var text: String }
    struct Last: Decodable, Sendable {
        var home: String; var homeId: Int?; var away: String; var awayId: Int?; var hg: Int; var ag: Int; var rating: Double?; var goals: Int; var assists: Int
        var title: String; var status: String; var scorers: [Scorer]; var you: String
        /// The minutes of his own goals and assists: "23', 67'".
        var goalsAt: String?; var assistsAt: String?
        /// What opens its report.
        var report: String
    }
    struct Stats: Decodable, Equatable, Sendable { var apps: Int; var goals: Int; var assists: Int; var avg: Double? }
    /// His club shots on half a pitch, 100 by 62 with the goal at the top. The first group is all of them, and the others do not overlap.
    struct Shots: Decodable, Sendable {
        struct Group: Decodable, Sendable { var key: String; var label: String; var shots: Int; var goals: Int; var rate: String? }
        struct Shot: Decodable, Sendable { var x: Double; var y: Double; var kind: String; var goal: Bool; var last: Bool }
        var groups: [Group]; var shots: [Shot]
    }
    struct Focus: Decodable, Sendable { var key: String; var label: String }
    struct FocusGroup: Decodable, Sendable { var name: String?; var options: [Focus] }
    struct Match: Decodable, Sendable { var opp: String; var gf: Int; var ga: Int; var result: String; var rating: Double?; var goals: Int; var assists: Int; var note: String; var report: String? }
    struct Place: Decodable, Sendable { var pos: Int; var club: String; var gd: Int; var pts: Int; var me: Bool }

    struct Headline: Decodable, Sendable {
        var kind: String; var text: String; var when: String
        /// The same subjects as on the website: a hat-trick, a big win, the player himself, an injury, a transfer, a new manager, a cup.
        static func icon(_ kind: String) -> String {
            ["hat": "soccerball", "big": "flame", "me": "star", "inj": "cross.case", "tr": "arrow.left.arrow.right", "mg": "chair", "cup": "trophy"][kind] ?? "newspaper"
        }
    }

    /// Nil for a goalkeeper and before the first team.
    var shots: Shots?
    var phase: String
    var pending: String?
    var when: String
    var league: String?
    var player: Player
    var check: CheckIn?
    var promotion: Promotion?
    var legacy: Legacy?
    var last: Last?
    var fitness: String
    var stats: Stats
    var focus: Focus?
    var focuses: [FocusGroup]
    var recent: [Match]
    var table: [Place]
    var next: Fixture?
    /// The badges of the next opponents, up to a whole block of matches, to load before they are needed.
    var ahead: [Int]
    /// Messages not opened yet.
    var unread: Int
    var news: [Headline]

    /// Five places to show: the top of the table, or the ones around the player's club when it is further down.
    var nearMe: [Place] { Self.near(table) }

    static func near(_ table: [Place]) -> [Place] {
        guard let mine = table.firstIndex(where: \.me), mine >= 5 else { return Array(table.prefix(5)) }
        return Array(table[max(0, min(mine - 2, table.count - 5))...].prefix(5))
    }
}
