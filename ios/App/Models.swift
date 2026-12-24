import Foundation

// What GAME.view(...) returns (src/56-bridge.js). Each struct lists only the fields the app reads so far.

/// What start and act return.
struct GameState: Decodable, Sendable {
    var phase: String?
    var pending: String?
}

struct Fixture: Decodable, Sendable {
    var opp: String
    var oppId: Int?
    var home: Bool
    var comp: String

    /// "Everton at home". A national team, or an opponent not drawn yet, has no badge and is shown by name only.
    var title: String { oppId == nil ? opp : opp + (home ? " at home" : " away") }
    /// "Matchday 11" out of "Premier League · Matchday 11".
    var round: String { comp.components(separatedBy: " · ").last ?? comp }
}

struct SeasonData: Decodable, Sendable {
    struct Player: Decodable, Sendable { var name: String; var club: String; var pos: String; var age: Int; var ovr: Int; var role: String }
    struct Scorer: Decodable, Sendable { var home: Bool; var text: String }
    struct Last: Decodable, Sendable {
        var home: String; var homeId: Int?; var away: String; var awayId: Int?; var hg: Int; var ag: Int; var rating: Double?
        var title: String; var status: String; var scorers: [Scorer]; var you: String
    }
    struct Stats: Decodable, Sendable { var apps: Int; var goals: Int; var assists: Int; var avg: Double? }
    struct Focus: Decodable, Sendable { var key: String; var label: String }
    struct FocusGroup: Decodable, Sendable { var name: String?; var options: [Focus] }
    struct Match: Decodable, Sendable { var opp: String; var gf: Int; var ga: Int; var result: String; var rating: Double?; var note: String }
    struct Place: Decodable, Sendable { var pos: Int; var club: String; var gd: Int; var pts: Int; var me: Bool }

    var phase: String
    var pending: String?
    var when: String
    var league: String?
    var player: Player
    var last: Last?
    var fitness: String
    var stats: Stats
    var focus: Focus?
    var focuses: [FocusGroup]
    var recent: [Match]
    var table: [Place]
    var next: Fixture?

    /// Five places to show: the top of the table, or the ones around the player's club when it is further down.
    var nearMe: [Place] { Self.near(table) }

    static func near(_ table: [Place]) -> [Place] {
        guard let mine = table.firstIndex(where: \.me), mine >= 5 else { return Array(table.prefix(5)) }
        return Array(table[max(0, min(mine - 2, table.count - 5))...].prefix(5))
    }
}

struct TeamData: Decodable, Sendable {
    struct Rival: Decodable, Sendable { var name: String; var ovr: Int }
    struct Man: Decodable, Sendable { var name: String; var pos: String; var ovr: Int; var me: Bool }

    var club: String
    var manager: String?
    var rival: Rival?
    var xi: [Man]
}

struct LeagueData: Decodable, Sendable {
    struct Place: Decodable, Sendable { var pos: Int; var club: String; var p: Int; var gd: Int; var pts: Int; var me: Bool }
    struct League: Decodable, Sendable { var id: Int; var name: String }

    var leagues: [League]
    var table: [Place]
}

struct CareerData: Decodable, Sendable {
    struct Attribute: Decodable, Sendable { var key: String; var label: String; var value: Int }
    struct Peak: Decodable, Sendable { var key: String; var label: String; var from: Int; var to: Int }
    struct Contract: Decodable, Sendable { var until: Int?; var wage: Double? }

    var ovr: Int
    var style: String?
    var value: String
    var peaks: [Peak]
    var attributes: [Attribute]
    var contract: Contract
}

struct SearchData: Decodable, Sendable {
    struct Player: Decodable, Sendable { var name: String; var pos: String; var club: String; var ovr: Int }
    struct Club: Decodable, Sendable { var id: Int; var name: String; var league: String }

    var players: [Player]
    var clubs: [Club]
}

/// Whatever is waiting for a choice.
struct PendingData: Decodable, Sendable {
    struct Option: Decodable, Sendable { var index: Int?; var kind: String?; var title: String; var text: String; var canAccept: Bool? }

    var type: String
    var title: String
    var text: String
    var options: [Option]
}
