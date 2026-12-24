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
    struct Last: Decodable, Sendable { var home: String; var away: String; var comp: String; var hg: Int; var ag: Int; var rating: Double? }
    struct Stats: Decodable, Sendable { var apps: Int; var goals: Int; var assists: Int }
    struct Place: Decodable, Sendable { var pos: Int; var club: String; var pts: Int; var me: Bool }

    var phase: String
    var pending: String?
    var player: Player
    var last: Last?
    var stats: Stats
    var table: [Place]
    var next: Fixture?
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
