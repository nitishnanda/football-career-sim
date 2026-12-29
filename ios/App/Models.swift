import Foundation

// What GAME (src/56-bridge.js) returns, shared by more than one screen. Each view has a file of its own (SeasonData, TeamData, ...),
// and each struct lists only the fields the app reads so far.

/// What start and act return.
struct GameState: Decodable, Sendable {
    var phase: String?
    var pending: String?
    /// What came of the action, ready to show.
    var note: String?
    /// What Sim 3 or Sim 10 played.
    var sim: Sim?
}

struct Sim: Decodable, Sendable {
    struct Game: Decodable, Sendable { var result: String; var home: String; var away: String; var hg: Int; var ag: Int; var report: String }
    struct Move<T: Decodable & Sendable>: Decodable, Sendable { var from: T; var to: T }
    var asked: Int; var played: Int
    /// Why it stopped early.
    var reason: String?
    var results: [Game]; var minutes: Int; var goals: Int; var assists: Int; var rating: String?; var position: Move<String>?; var ovr: Move<Int>?
}

struct Fixture: Decodable, Sendable {
    var opp: String
    var oppId: Int?
    var home: Bool
    var neutral: Bool
    var comp: String
    /// Only on the next match: the competition and the round apart, and the badge of a club competition.
    var name: String?; var round: String?; var badge: Int?
    /// Only on the next match: "lg", "cup", "eu", "po", "yth" or "nat".
    var kind: String?
    /// "Sat 14 Nov · 15:00".
    var date: String
    /// Set on the next match when it is one for his country.
    struct National: Decodable, Sendable { var nat: String; var natId: Int?; var opp: String; var oppId: Int?; var comp: String }
    var intl: National?

    /// "Everton at home", or just "Everton" on neutral ground. A national team, or an opponent not drawn yet, has no badge and is shown by name only.
    var title: String { oppId == nil || neutral ? opp : opp + (home ? " at home" : " away") }
    /// The next match in one line: with his country it is one team against the other.
    var headline: String { intl.map { "\($0.nat) v \($0.opp)" } ?? title }
}
